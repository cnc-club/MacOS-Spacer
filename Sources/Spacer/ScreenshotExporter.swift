import AppKit
import SwiftUI

/// Exports the actual native views with sample data. Does not capture or control
/// other applications, alter display settings, or start sleep prevention.
@MainActor enum ScreenshotExporter {
    static func run(into directory: URL) throws {
        guard CommandLine.arguments.contains("--demo") else { throw CocoaError(.userCancelled) }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let preferences = UserDefaults.standard
        let previous = preferences.object(forKey: "appLanguage")
        defer {
            if let previous { preferences.set(previous, forKey: "appLanguage") }
            else { preferences.removeObject(forKey: "appLanguage") }
        }
        NSApplication.shared.setActivationPolicy(.prohibited)
        var cases = Localization.languages.map { (name: "stay-awake-" + $0.code, language: $0.code, tab: 2) }
        cases += [("disk-space-en", "en", 0), ("process-monitor-en", "en", 1), ("process-monitor-ru", "ru", 1)]
        for item in cases {
            preferences.set(item.language, forKey: "appLanguage")
            let view = UnifiedView(initialTab: item.tab)
                .background(Color(nsColor: .windowBackgroundColor))
                .environment(\.colorScheme, .dark)
            let host = NSHostingView(rootView: view)
            let frame = NSRect(x: 0, y: 0, width: 1200, height: 860)
            let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.isReleasedWhenClosed = false
            window.contentView = host
            host.frame = frame
            // Offscreen layout still runs native SwiftUI/AppKit controls and the
            // sample-data loaders. No window is shown on the user's desktop.
            host.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(1.0))
            host.layoutSubtreeIfNeeded()
            guard let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { throw CocoaError(.fileWriteUnknown) }
            host.cacheDisplay(in: host.bounds, to: bitmap)
            guard let png = bitmap.representation(using: .png, properties: [:]) else { throw CocoaError(.fileWriteUnknown) }
            try png.write(to: directory.appendingPathComponent(item.name + ".png"))
            window.contentView = nil
            window.close()
            print("EXPORTED: \(item.name).png (native views, sample data)")
        }
    }
}
