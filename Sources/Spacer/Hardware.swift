import Foundation
import IOKit
import IOKit.pwr_mgt
import IOKit.ps

enum Hardware {
    static func prop(_ service: io_registry_entry_t, _ key: String) -> Any? {
        IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue()
    }

    static func rootValue(_ key: String) -> Bool? {
        let root = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("IOPMrootDomain"))
        guard root != 0 else { return nil }
        defer { IOObjectRelease(root) }
        return prop(root, key) as? Bool
    }

    static func power() -> BatteryInfo {
        var result = BatteryInfo(criticalHeat: ProcessInfo.processInfo.thermalState == .critical)
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else { return result }
        for item in list {
            guard let row = IOPSGetPowerSourceDescription(info, item)?.takeUnretainedValue() as? [String:Any],
                  row[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let charge = row[kIOPSCurrentCapacityKey] as? Int,
                  let max = row[kIOPSMaxCapacityKey] as? Int, max > 0 else { continue }
            result.percent = charge * 100 / max
            result.plugged = row[kIOPSPowerSourceStateKey] as? String == kIOPSACPowerValue
            break
        }
        return result
    }

    // Only request USB descriptors. No serial numbers, ADB, pairing or file access.
    static func phone() -> String? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOUSBHostDevice"), &iterator) == KERN_SUCCESS
        else { return nil }
        defer { IOObjectRelease(iterator) }
        while true {
            let device = IOIteratorNext(iterator)
            guard device != 0 else { return nil }
            defer { IOObjectRelease(device) }
            let name = prop(device,"USB Product Name") as? String ?? ""
            let vendor = prop(device,"idVendor") as? Int ?? 0
            let product = prop(device,"idProduct") as? Int ?? 0
            guard vendor != 0x05ac, (prop(device,"bDeviceClass") as? Int) != 9 else { continue }
            var interfaces = [String]()
            var adb = false
            var children: io_iterator_t = 0
            if IORegistryEntryGetChildIterator(device, kIOServicePlane, &children) == KERN_SUCCESS {
                defer { IOObjectRelease(children) }
                while true {
                    let child = IOIteratorNext(children)
                    guard child != 0 else { break }
                    defer { IOObjectRelease(child) }
                    if let label = prop(child, "USB Interface Name") as? String { interfaces.append(label) }
                    if (prop(child,"bInterfaceClass") as? Int) == 255 &&
                       (prop(child,"bInterfaceSubClass") as? Int) == 66 &&
                       (prop(child,"bInterfaceProtocol") as? Int) == 1 { adb = true }
                }
            }
            let candidate = PhoneDevice(vendor: vendor, product: product, name: name, interfaces: interfaces, adb: adb)
            if candidate.isAndroid { return name.isEmpty ? "Android" : String(name.prefix(60)) }
        }
    }
}

/// Short renewable assertions cover idle sleep and on-AC dark wake. Closing
/// the lid on battery also needs the dedicated service. Never keep the screen lit.
final class IdleBlocker {
    private var ids = [IOPMAssertionID]()
    private var lastRefresh = 0.0

    @discardableResult func apply(_ active: Bool) -> Bool {
        guard active else { release(); return false }
        let now = ProcessInfo.processInfo.systemUptime
        guard ids.isEmpty || now - lastRefresh >= 12 else { return true }
        var fresh: [IOPMAssertionID] = []
        for kind in [kIOPMAssertPreventUserIdleSystemSleep, kIOPMAssertionTypePreventSystemSleep] {
            var id: IOPMAssertionID = 0
            let rc = IOPMAssertionCreateWithDescription(kind as CFString, "Spacer - Active Codex sessions" as CFString,
                        nil, nil, nil, 35, kIOPMAssertionTimeoutActionRelease as CFString, &id)
            if rc == kIOReturnSuccess { fresh.append(id) }
        }
        release()
        ids = fresh
        lastRefresh = now
        return !ids.isEmpty
    }

    func release() {
        for id in ids { IOPMAssertionRelease(id) }
        ids.removeAll()
    }
    deinit { release() }
}
