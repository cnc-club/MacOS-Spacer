import Foundation

protocol PowerSwitch: AnyObject {
    var marked: Bool { get }
    var disabled: Bool? { get }
    func mark() -> Bool
    func unmark() -> Bool
    func setDisabled(_ value: Bool) -> Bool
}

/// Only the service uses this, on one queue. A durable marker is written BEFORE
/// changing power settings. On restart an abandoned lease is always released first.
final class LidState {
    private let power: PowerSwitch
    private var leases: [UUID: TimeInterval] = [:]
    private(set) var needsRecovery: Bool
    init(_ power: PowerSwitch) {
        self.power = power
        self.needsRecovery = power.marked
        if needsRecovery { _ = restore() }
    }

    var hasClients: Bool { !leases.isEmpty }

    func request(_ value: Bool, from id: UUID, now: TimeInterval) -> LidResult {
        leases[id] = value ? now + LidService.ttl : nil
        return reconcile(now: now)
    }

    @discardableResult func reconcile(now: TimeInterval) -> LidResult {
        leases = leases.filter { $0.value > now }
        if needsRecovery && !restore() { return .failure }
        if leases.isEmpty { return restore() ? .idle : .failure }
        guard let disabled = power.disabled else { return .failure }
        if disabled { return power.marked ? .held : .external }
        guard power.marked || power.mark() else { return .failure }
        if power.setDisabled(true) { return .held }
        needsRecovery = true
        _ = restore()
        return .failure
    }

    @discardableResult func restore() -> Bool {
        guard power.marked else { needsRecovery = false; return true }
        needsRecovery = true
        // Setting zero also fixes the on-disk preference after an interrupted pmset.
        guard power.setDisabled(false), power.unmark() else { return false }
        needsRecovery = false
        return true
    }
}
