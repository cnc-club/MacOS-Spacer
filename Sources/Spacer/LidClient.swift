import Foundation

/// Main-queue-only client. Closing the connection cancels the lease even on SIGKILL.
/// The short expiry is independent of connection cleanup (covers a hung app).
final class LidClient {
    private var link: NSXPCConnection?
    private var lastSent = -Double.infinity
    private var lastReply = -Double.infinity
    private(set) var result = LidResult.idle
    var changed: (() -> Void)?

    func drive(_ active: Bool) {
        guard active else { disconnect(); return }
        let now = LidService.now
        if link != nil && now - lastSent < 6 { return }
        if link != nil && now - lastReply > 14 { disconnect() }
        if link == nil {
            if now - lastSent < 4 { return }
            guard let linkCDHash = PowerIdentity.value("linkCDHash") else { result = .unavailable; return }
            let connection = NSXPCConnection(serviceName: "local.spacer.app.PowerLink")
            connection.remoteObjectInterface = NSXPCInterface(with: LidProtocol.self)
            connection.setCodeSigningRequirement("cdhash H\"\(linkCDHash)\"")
            let invalid = { [weak self, weak connection] in
                DispatchQueue.main.async { [weak self, weak connection] in
                    guard let self, let connection, self.link === connection else { return }
                    self.link = nil
                    connection.invalidate()
                    self.result = .unavailable
                    self.changed?()
                }
            }
            connection.invalidationHandler = invalid
            connection.interruptionHandler = invalid
            link = connection
            lastReply = now
            connection.resume()
        }
        lastSent = now
        guard let endpoint = link else { return }
        let proxy = endpoint.remoteObjectProxyWithErrorHandler { [weak endpoint] _ in
            endpoint?.invalidate()
        } as? LidProtocol
        proxy?.request(true) { [weak self, weak endpoint] code in
            DispatchQueue.main.async { [weak self, weak endpoint] in
                guard let self, let endpoint, self.link === endpoint else { return }
                self.lastReply = LidService.now
                self.result = LidResult(rawValue: code) ?? .failure
                self.changed?()
            }
        }
    }

    func disconnect() {
        let old = link
        link = nil
        result = .idle
        lastSent = -Double.infinity
        old?.invalidate()
    }
    deinit { link?.invalidate() }
}
