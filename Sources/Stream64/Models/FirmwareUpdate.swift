import Foundation

struct FirmwareUpdate: Equatable {
    let installed: String
    let available: String
    let downloadURL: URL

    var description: String {
        "Firmware update available: v\(available) (installed: v\(installed))"
    }

    /// Compare the two independent release lines using /v1/info, never the
    /// editable device name or hostname. Unknown builds get no recommendation.
    init?(info: UltimateAPIClient.DeviceInfo) {
        guard let product = info.product, let raw = info.firmwareVersion else { return nil }
        let model = product.lowercased().filter { $0.isLetter || $0.isNumber }
        let commodore = model.contains("c64ultimate") || model.contains("commodore64ultimate")
            || model == "c64u"
        if commodore {
            available = "1.2.1"
            downloadURL = URL(string: "https://commodore.net/downloads")!
        } else if model.contains("ultimate64") || model.hasPrefix("u64")
                    || model.contains("ultimateii") || model.hasPrefix("u2plus") {
            available = "3.15a"
            downloadURL = URL(string: "https://ultimate64.com/Firmware")!
        } else {
            return nil
        }

        var version = raw.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if version.hasPrefix("v") { version.removeFirst() }
        guard let current = Self.components(version),
              let target = Self.components(available) else { return nil }
        // Early C64 Ultimate firmware shipped under the old 3.14 label.
        if commodore && current.major == 3 && current.minor == 14 {
            installed = "1.0.0"
        } else {
            guard current < target else { return nil }
            installed = version
        }
    }

    /// A letter is a maintenance release (3.15 < 3.15a < 3.15b).
    /// A prerelease sorts just below the corresponding final build.
    private static func components(_ value: String) -> (
        major: Int, minor: Int, patch: Int, revision: String, final: Int
    )? {
        let pattern = #/([0-9]+)\.([0-9]+)(?:\.([0-9]+))?([a-z]?)(?:[ -]?(rc|alpha|beta)[ .-]?[0-9]*)?/#
        guard let match = value.wholeMatch(of: pattern),
              let major = Int(match.1), let minor = Int(match.2),
              let patch = Int(match.3 ?? "0") else { return nil }
        return (major, minor, patch, String(match.4), match.5 == nil ? 1 : 0)
    }
}
