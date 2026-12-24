import CoreGraphics
import Foundation

/// The macOS request sleeps all displays, so let the OS manage docking setups.
/// Never change display timeouts/brightness or send a synthetic wake event.
final class DisplayManager {
    private var policy = DisplayPolicy()

    func update(active: Bool) {
        let closed = active && Hardware.rootValue("AppleClamshellState") == true
        guard closed else { policy = DisplayPolicy(); return }
        var ids = [CGDirectDisplayID](repeating: 0, count: 32)
        var count: UInt32 = 0
        guard CGGetOnlineDisplayList(UInt32(ids.count), &ids, &count) == .success else { return }
        let online = ids.prefix(Int(count))
        let external = online.contains { CGDisplayIsBuiltin($0) == 0 }
        let lit = online.contains { CGDisplayIsBuiltin($0) != 0 && CGDisplayIsAsleep($0) == 0 }
        guard policy.request(closed:closed, active:active, hasExternal:external, panelLit:lit, now:LidService.now),
              Hardware.rootValue("AppleClamshellState") == true else { return }
        let task = Process()
        task.executableURL = URL(fileURLWithPath:"/usr/bin/pmset")
        task.arguments = ["displaysleepnow"]
        task.standardOutput = FileHandle.nullDevice
        task.standardError = FileHandle.nullDevice
        try? task.run()
    }
}
