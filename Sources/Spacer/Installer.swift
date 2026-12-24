import Foundation
import Security

/// The client and helper are built locally without a Developer ID. Pin the exact
/// executable on both sides of the XPC connection, not just its bundle ID.
enum Installer {
    enum Problem: Error { case signature, bundle, cancelled, authorization }
    static let uid = getuid()
    static var clientHash: String? { PowerIdentity.value("linkCDHash") }

    static var present: Bool { FileManager.default.fileExists(atPath: LidService.plist) }
    static var ready: Bool {
        guard FileManager.default.isExecutableFile(atPath: LidService.binary), let clientHash,
              let data = try? Data(contentsOf: URL(fileURLWithPath: LidService.plist)),
              let dict = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String:Any],
              let args = dict["ProgramArguments"] as? [String] else { return false }
        return args == [LidService.binary, String(uid), clientHash]
    }

    static func servicePlist() throws -> Data {
        guard let clientHash else { throw Problem.signature }
        let dict: [String:Any] = [
            "Label": LidService.name,
            "ProgramArguments": [LidService.binary, String(uid), clientHash],
            "MachServices": [LidService.name:true],
            "AssociatedBundleIdentifiers": ["local.spacer.app"],
            "KeepAlive": ["PathState": [LidService.marker:true]],
            "RunAtLoad": true,
            "ThrottleInterval": 2,
            "ExitTimeOut": 12,
            "ProcessType": "Background",
            "Umask": 63
        ]
        return try PropertyListSerialization.data(fromPropertyList: dict, format: .xml, options: 0)
    }

    static func quoted(_ val: String) -> String { "'" + val.replacingOccurrences(of: "'", with: "'\\''") + "'" }

    // No user-writable script ever runs as root. Stage, validate and atomically
    // replace the two fixed files. The only variable path is the quoted input binary.
    static func command(remove: Bool, bundledTool: String) throws -> String {
        let tool = LidService.binary, plist = LidService.plist, marker = LidService.marker
        let stop = """
        if /bin/launchctl print system/\(LidService.name) >/dev/null 2>&1; then
          /bin/launchctl bootout system/\(LidService.name)
        fi
        if [ -e \(marker) ]; then
          \(tool) --restore
          test ! -e \(marker)
        fi
        """
        let prefix = """
        set -eu
        export PATH=/usr/bin:/bin:/usr/sbin:/sbin
        umask 077

        """
        if remove {
            return prefix + stop + """

            if [ -f \(plist) ]; then /bin/unlink \(plist); fi
            if [ -f \(tool) ]; then /bin/unlink \(tool); fi
            """
        }
        guard let helperSHA256 = PowerIdentity.value("helperSHA256") else { throw Problem.signature }
        let encoded = try servicePlist().base64EncodedString()
        return prefix + """
        tmp=$(/usr/bin/mktemp -d /Library/PrivilegedHelperTools/.spacer.XXXXXXXX)
        trap '/bin/rm -f "$tmp/daemon" "$tmp/config"; /bin/rmdir "$tmp"' EXIT
        /usr/bin/install -o root -g wheel -m 0755 \(quoted(bundledTool)) "$tmp/daemon"
        digest=$(/usr/bin/openssl dgst -sha256 -r "$tmp/daemon")
        test "${digest%% *}" = '\(helperSHA256)'
        /usr/bin/codesign --verify --strict "$tmp/daemon"
        /usr/bin/printf '%s' '\(encoded)' | /usr/bin/base64 -D > "$tmp/config"
        /usr/bin/plutil -lint "$tmp/config" >/dev/null
        /usr/sbin/chown root:wheel "$tmp/config"
        /bin/chmod 0644 "$tmp/config"
        \(stop)
        /bin/mv -f "$tmp/daemon" \(tool)
        /bin/mv -f "$tmp/config" \(plist)
        /bin/launchctl bootstrap system \(plist)
        """
    }

    static func appleScript(_ shell: String, remove: Bool) -> String {
        let escaped = shell.replacingOccurrences(of: "\\", with: "\\\\")
                           .replacingOccurrences(of: "\"", with: "\\\"")
        let prompt = T(remove ? "Remove the Spacer closed-lid service" : "Install the Spacer closed-lid service")
        return "do shell script \"\(escaped)\" with administrator privileges with prompt \"\(prompt)\""
    }

    static func change(remove: Bool) throws {
        guard let tool = Bundle.main.url(forResource: LidService.name, withExtension: nil) else { throw Problem.bundle }
        let shell = try command(remove: remove, bundledTool: tool.path)
        var error: NSDictionary?
        guard let script = NSAppleScript(source: appleScript(shell, remove: remove)) else { throw Problem.bundle }
        _ = script.executeAndReturnError(&error)
        if error != nil {
            if error?[NSAppleScript.errorNumber] as? Int == -128 { throw Problem.cancelled }
            throw Problem.authorization
        }
    }
}
