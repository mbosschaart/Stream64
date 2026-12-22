import Combine
import Foundation

/// Exactly the settings edited in the floating Picture Controls panel.
struct PictureValues: Codable, Equatable {
    var brightness, color, tint, contrast: Double
    var scanlineStrength, bloomAmount, maskIntensity, barrelDistortion: Double
    var reflection: Bool
    var bezelStyle: BezelChoice
    var maskType: CRTMaskType

    @MainActor
    init(_ display: DisplaySettings) {
        brightness = display.monBrightness
        color = display.monColor
        tint = display.monTint
        contrast = display.monContrast
        scanlineStrength = display.crtScanlineStrength
        bloomAmount = display.crtBloomAmount
        maskIntensity = display.crtMaskIntensity
        barrelDistortion = display.crtBarrelDistortion
        reflection = display.bezelReflection
        bezelStyle = display.bezelStyle
        maskType = display.crtMaskType
    }

    /// Keep slider drags off the viewer's SwiftUI update path.
    @MainActor
    func preview(on display: DisplaySettings) {
        display.picture.brightness = Float(brightness)
        display.picture.saturation = Float(color)
        display.picture.tint = Float(tint)
        display.picture.contrast = Float(contrast)
        display.optics.scanlineStrength = Float(scanlineStrength)
        display.optics.bloomAmount = Float(bloomAmount)
        display.optics.maskIntensity = Float(maskIntensity)
        display.optics.barrelDistortion = Float(barrelDistortion)
        if display.bezelReflection != reflection { display.bezelReflection = reflection }
        if display.crtMaskType != maskType { display.crtMaskType = maskType }
        if display.bezelStyle != bezelStyle { display.bezelStyle = bezelStyle }
    }

    @MainActor
    func apply(to display: DisplaySettings) {
        preview(on: display)
        display.monBrightness = brightness
        display.monColor = color
        display.monTint = tint
        display.monContrast = contrast
        display.crtScanlineStrength = scanlineStrength
        display.crtBloomAmount = bloomAmount
        display.crtMaskIntensity = maskIntensity
        display.crtBarrelDistortion = barrelDistortion
    }
}

struct PictureProfile: Codable, Identifiable {
    let id: UUID
    var name: String
    var values: PictureValues
}

@MainActor
final class PictureProfileStore: ObservableObject {
    @Published private(set) var profiles: [PictureProfile]
    private let defaults: UserDefaults
    private let key: String

    init(deviceID: UUID, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        key = "pictureProfiles.\(deviceID.uuidString)"
        profiles = defaults.data(forKey: key).flatMap {
            try? JSONDecoder().decode([PictureProfile].self, from: $0)
        } ?? []
    }

    func validName(_ input: String, excluding id: UUID? = nil) -> String? {
        let name = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, !profiles.contains(where: {
            $0.id != id && $0.name.caseInsensitiveCompare(name) == .orderedSame
        }) else { return nil }
        return name
    }

    func create(name: String, values: PictureValues) -> UUID? {
        guard let name = validName(name) else { return nil }
        let profile = PictureProfile(id: UUID(), name: name, values: values)
        profiles.append(profile)
        save()
        return profile.id
    }

    func rename(_ id: UUID, to input: String) {
        guard let index = profiles.firstIndex(where: { $0.id == id }),
              let name = validName(input, excluding: id) else { return }
        profiles[index].name = name
        save()
    }

    func update(_ id: UUID, values: PictureValues) {
        guard let index = profiles.firstIndex(where: { $0.id == id }) else { return }
        profiles[index].values = values
        save()
    }

    func delete(_ id: UUID) {
        profiles.removeAll { $0.id == id }
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(profiles) {
            defaults.set(data, forKey: key)
        }
    }
}
