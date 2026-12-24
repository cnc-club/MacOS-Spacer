import Foundation

struct PhoneDevice {
    let vendor: Int
    let product: Int
    let name: String
    let interfaces: [String]
    let adb: Bool

    var isAndroid: Bool {
        let title = name.lowercased()
        let labels = ([title] + interfaces.map { $0.lowercased() }).joined(separator: " ")
        if vendor == 0x05ac { return false }
        if adb || labels.contains("android") || labels.contains("adb interface") { return true }
        if ["hub", "ssd", "flash drive", "storage", "keyboard", "mouse", "webcam",
            "headset", "display", "monitor", "printer", "dock", "watch", "buds",
            "wifi", "wi-fi", "tv stick", "modem", "camera"].contains(where: title.contains) { return false }
        if vendor == 0x18d1 && (0x4ee0...0x4ee9).contains(product) { return true }
        if vendor == 0x04e8 && [0x6860, 0x6863, 0x6864, 0x6865, 0x6866, 0x686c, 0x6877].contains(product) { return true }
        if ["pixel ", "galaxy ", "sm-g", "sm-a", "sm-s", "sm-f", "moto ", "redmi", "mi phone",
            "poco ", "xiaomi ", "oneplus", "realme", "oppo ", "vivo ", "honor ", "nothing phone",
            "huawei p", "huawei mate", "xperia", "smartphone"].contains(where: title.contains) { return true }
        let brands = [0x18d1,0x04e8,0x12d1,0x2717,0x22b8,0x2a70,0x22d9,0x2d95,0x0bb4,0x0fce,0x2a45,0x1004,0x17ef,0x19d2,0x2d01,0x339b]
        return brands.contains(vendor) && (labels.contains("mtp") || labels.contains("phone"))
    }
}

struct BatteryInfo: Equatable {
    var percent: Int? = nil
    var plugged = false
    var criticalHeat = false
    var low: Bool { !plugged && (percent ?? 100) <= 10 }
}

enum GuardReason: Equatable {
    case off, idle, lowBattery, hot, work, usb, both
    var active: Bool { self == .work || self == .usb || self == .both }

    static func choose(enabled: Bool, sessions: Int, phoneEnabled: Bool, detected: Bool,
                       timed: Bool, battery: BatteryInfo) -> GuardReason {
        guard enabled else { return .off }
        let work = sessions > 0
        let usb = phoneEnabled && (detected || timed)
        guard work || usb else { return .idle }
        if battery.criticalHeat { return .hot }
        if battery.low { return .lowBattery }
        if work && usb { return .both }
        return work ? .work : .usb
    }
}

func pluralSessions(_ n: Int) -> String {
    switch (n % 100, n % 10) {
    case (11...14,_): return "\(n) сессий"
    case (_,1): return "\(n) сессия"
    case (_,2...4): return "\(n) сессии"
    default: return "\(n) сессий"
    }
}

/// If a notification re-lights the panel, allow a new request after it has slept.
/// Throttle retries and stop if the OS keeps the panel on for other reasons.
struct DisplayPolicy {
    private var attempts = 0
    private var last = -Double.infinity
    mutating func request(closed: Bool, active: Bool, hasExternal: Bool, panelLit: Bool, now: Double) -> Bool {
        guard closed && active && !hasExternal && panelLit else {
            attempts = 0
            if !closed || !active || hasExternal { last = -Double.infinity }
            return false
        }
        guard attempts < 3 && now - last >= 8 else { return false }
        last = now
        attempts += 1
        return true
    }
}
