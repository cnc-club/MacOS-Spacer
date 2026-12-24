import Foundation
import IOKit
import Darwin

/// Root side: no SQL, access to the user's home, user paths or general command interface.
final class SystemPower: PowerSwitch {
    var marked: Bool { access(LidService.marker, F_OK) == 0 }
    var disabled: Bool? {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return nil }
        defer { IOObjectRelease(root) }
        return IORegistryEntryCreateCFProperty(root, "SleepDisabled" as CFString, kCFAllocatorDefault, 0)?
            .takeRetainedValue() as? Bool
    }

    func mark() -> Bool {
        let fd = open(LidService.marker, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { return false }
        let synced = fsync(fd) == 0
        close(fd)
        if !synced { _ = unmark() }
        return synced
    }

    func unmark() -> Bool { unlink(LidService.marker) == 0 || errno == ENOENT }

    func setDisabled(_ value: Bool) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/pmset")
        process.arguments = ["-a", "disablesleep", value ? "1" : "0"]
        process.environment = ["PATH":"/usr/bin:/bin:/usr/sbin:/sbin", "HOME":"/var/root"]
        let ended = DispatchSemaphore(value: 0)
        process.terminationHandler = { _ in ended.signal() }
        do { try process.run() } catch { return false }
        if ended.wait(timeout: .now() + 4) == .timedOut {
            if process.isRunning { process.terminate() }
            if ended.wait(timeout: .now() + 1) == .timedOut && process.isRunning {
                kill(process.processIdentifier, SIGKILL)
            }
            return false
        }
        guard process.terminationStatus == 0 else { return false }
        for _ in 0..<15 {
            if disabled == value { return true }
            usleep(60_000)
        }
        return disabled == value
    }
}

private final class Client: NSObject, LidProtocol {
    let id = UUID()
    let server: Server
    init(server: Server) { self.server = server }
    func request(_ keepAwake: Bool, withReply reply: @escaping (Int) -> Void) {
        server.queue.async { [self] in
            guard server.clients.contains(id) else { reply(LidResult.unavailable.rawValue); return }
            reply(server.state.request(keepAwake, from: id, now: LidService.now).rawValue)
        }
    }
    func invalidate() {
        server.queue.async { [self] in
            server.clients.remove(id)
            _ = server.state.request(false, from: id, now: LidService.now)
            server.lastDisconnect = LidService.now
        }
    }
}

private final class Server: NSObject, NSXPCListenerDelegate {
    let uid: uid_t
    let clientHash: String
    let queue = DispatchQueue(label: "local.spacer.lid.power")
    let state = LidState(SystemPower())
    var clients = Set<UUID>()
    var lastDisconnect = LidService.now

    init(uid: uid_t, hash: String) { self.uid = uid; self.clientHash = hash }

    func listener(_ listener: NSXPCListener, shouldAcceptNewConnection connection: NSXPCConnection) -> Bool {
        guard connection.effectiveUserIdentifier == uid else { return false }
        connection.setCodeSigningRequirement("cdhash H\"\(clientHash)\"")
        let client = Client(server: self)
        connection.exportedInterface = NSXPCInterface(with: LidProtocol.self)
        connection.exportedObject = client
        connection.invalidationHandler = { client.invalidate() }
        queue.sync { _ = clients.insert(client.id) }
        connection.resume()
        return true
    }

    func run() -> Never {
        let listener = NSXPCListener(machServiceName: LidService.name)
        listener.delegate = self
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 3, repeating: 3, leeway: .milliseconds(250))
        timer.setEventHandler { [self] in
            let now = LidService.now
            state.reconcile(now: now)
            if clients.isEmpty && !state.needsRecovery && now - lastDisconnect > 20 { exit(0) }
        }
        signal(SIGTERM, SIG_IGN)
        let term = DispatchSource.makeSignalSource(signal: SIGTERM, queue: queue)
        term.setEventHandler { [self] in exit(state.restore() ? 0 : 1) }
        term.resume()
        timer.resume()
        listener.resume()
        withExtendedLifetime((listener, term, timer, self)) { dispatchMain() }
    }
}

@main struct DaemonMain {
    static func main() {
        guard geteuid() == 0 else { exit(77) }
        if CommandLine.arguments == [LidService.binary, "--restore"] {
            let state = LidState(SystemPower())
            exit(state.needsRecovery ? 1 : 0)
        }
        let args = CommandLine.arguments
        guard args.count == 3, let uid = uid_t(args[1]), uid > 0,
              args[2].utf8.count == 40, args[2].allSatisfy({ $0.isHexDigit }) else { exit(64) }
        Server(uid: uid, hash: args[2]).run()
    }
}
