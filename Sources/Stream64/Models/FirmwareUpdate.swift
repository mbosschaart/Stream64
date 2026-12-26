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
        guard let raw = info.firmwareVersion else { return nil }
        let model = info.modelID
        let commodore = model.contains("c64ultimate") || model.contains("commodore64ultimate")
            || model == "c64u"
        if commodore {
            available = "1.2.1"
            downloadURL = URL(string: "https://commodore.net/downloads")!
        } else if info.isUltimateBoard {
            available = "3.16"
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
    fileprivate static func components(_ value: String) -> (
        major: Int, minor: Int, patch: Int, revision: String, final: Int
    )? {
        let pattern = #/([0-9]+)\.([0-9]+)(?:\.([0-9]+))?([a-z]?)(?:[ -]?(rc|alpha|beta)[ .-]?[0-9]*)?/#
        guard let match = value.wholeMatch(of: pattern),
              let major = Int(match.1), let minor = Int(match.2),
              let patch = Int(match.3 ?? "0") else { return nil }
        return (major, minor, patch, String(match.4), match.5 == nil ? 1 : 0)
    }
}

extension UltimateAPIClient.DeviceInfo {
    fileprivate var modelID: String {
        (product ?? "").lowercased().filter { $0.isLetter || $0.isNumber }
    }

    fileprivate var isUltimateBoard: Bool {
        modelID.contains("ultimate64") || modelID.hasPrefix("u64")
            || modelID.contains("ultimateii") || modelID.hasPrefix("u2plus")
            || product?.lowercased().hasPrefix("u2+") == true
    }

    var isUltimateBoard316: Bool {
        guard isUltimateBoard,
              var value = firmwareVersion?.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        else { return false }
        if value.hasPrefix("v") { value.removeFirst() }
        guard let version = FirmwareUpdate.components(value) else { return false }
        return version.final == 1 && version >= (3, 16, 0, "", 1)
    }

    var isUltimate64With316: Bool {
        isUltimateBoard316 && (modelID.contains("ultimate64") || modelID.hasPrefix("u64"))
    }

    var supportsLivePalette: Bool { isUltimate64With316 }

    var supportsMonitorDebugger: Bool {
        isUltimate64With316 || (isUltimateBoard316 &&
            (product?.contains("+") == true || modelID.contains("plus")))
    }
}
