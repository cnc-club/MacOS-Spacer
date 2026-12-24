import Foundation

// The persistent service trusts this small, versioned XPC client. Changes to the
// UI, languages, screenshots, or Codex reader do not change its code signature.
private final class Link: NSObject, LidProtocol {
    private let remote: NSXPCConnection
    init(_ connection: NSXPCConnection) {
        remote = NSXPCConnection(machServiceName:LidService.name, options:.privileged)
        super.init()
        remote.remoteObjectInterface = NSXPCInterface(with:LidProtocol.self)
        remote.setCodeSigningRequirement("cdhash H\"\(helperCDHash)\"")
        remote.interruptionHandler = { [weak connection] in connection?.invalidate() }
        remote.invalidationHandler = { [weak connection] in connection?.invalidate() }
        remote.resume()
    }
    func request(_ keepAwake: Bool, withReply reply: @escaping (Int) -> Void) {
        if !keepAwake { reply(LidResult.idle.rawValue); disconnect(); return }
        let proxy = remote.remoteObjectProxyWithErrorHandler { _ in reply(LidResult.unavailable.rawValue) } as? LidProtocol
        proxy?.request(keepAwake, withReply:reply)
    }
    func disconnect() { remote.invalidate() }
    deinit { remote.invalidate() }
}

private final class Listener: NSObject, NSXPCListenerDelegate {
    func listener(_ listener:NSXPCListener,shouldAcceptNewConnection connection:NSXPCConnection) -> Bool {
        guard connection.effectiveUserIdentifier == getuid(), getuid() != 0 else { return false }
        let link = Link(connection)
        connection.exportedInterface = NSXPCInterface(with:LidProtocol.self)
        connection.exportedObject = link
        connection.invalidationHandler = { link.disconnect() }
        connection.resume()
        return true
    }
}

@main struct PowerLink {
    static func main() {
        let delegate = Listener(), listener = NSXPCListener.service()
        listener.delegate = delegate
        withExtendedLifetime(delegate) { listener.resume() }
    }
}
