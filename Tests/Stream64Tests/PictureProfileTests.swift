import XCTest
@testable import Stream64

final class PictureProfileTests: XCTestCase {
    @MainActor
    func testProfilesSaveLiveEditsAcrossReopenAndStayPerDevice() async throws {
        let id = UUID()
        let suite = "PictureProfileTests.\(id)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = PictureProfileStore(deviceID: id, defaults: defaults)
        let display = DisplaySettings(deviceID: id)
        var values = PictureValues(display)
        let original = values
        let first = try XCTUnwrap(store.create(name: "  Day ", values: values))
        XCTAssertNil(store.create(name: "day", values: values))
        XCTAssertNil(store.create(name: "  ", values: values))
        values.brightness = 0.13
        values.preview(on: display)
        XCTAssertEqual(display.picture.brightness, 0.13)
        XCTAssertEqual(display.monBrightness, original.brightness)
        let second = try XCTUnwrap(store.create(name: "Night", values: values))
        store.rename(first, to: "NIGHT")
        XCTAssertEqual(store.profiles.first?.name, "Day")
        store.rename(first, to: "Sunlight")
        values.tint = 0.42
        store.update(second, values: values)
        let reopened = PictureProfileStore(deviceID: id, defaults: defaults)
        XCTAssertEqual(reopened.profiles.map(\.name), ["Sunlight", "Night"])
        XCTAssertEqual(reopened.profiles.map(\.values), [original, values])
        XCTAssertTrue(PictureProfileStore(deviceID: UUID(), defaults: defaults).profiles.isEmpty)
        reopened.delete(first)
        XCTAssertEqual(PictureProfileStore(deviceID: id, defaults: defaults).profiles.map(\.id), [second])
    }

    @MainActor
    func testApplyRestoresAllPanelControlsAndLeavesOtherDisplaySettingsAlone() async {
        let id = UUID()
        defer { UserDefaults.standard.removeObject(forKey: "displaySettings.\(id.uuidString)") }
        let display = DisplaySettings(deviceID: id)
        let original = PictureValues(display)
        let filter = display.filterMode
        let palette = display.palette
        let scaling = display.scalingMode
        var values = original
        values.brightness = 0.1
        values.color = 0.2
        values.tint = 0.3
        values.contrast = 0.4
        values.scanlineStrength = 0.6
        values.bloomAmount = 0.7
        values.maskIntensity = 0.8
        values.barrelDistortion = 0.9
        values.reflection.toggle()
        values.bezelStyle = .sx64
        values.maskType = .slotMask
        values.apply(to: display)
        XCTAssertEqual(PictureValues(display), values)
        XCTAssertEqual(display.picture.saturation, 0.2)
        XCTAssertEqual(display.optics.barrelDistortion, 0.9)
        XCTAssertEqual(display.filterMode, filter)
        XCTAssertEqual(display.palette, palette)
        XCTAssertEqual(display.scalingMode, scaling)
        original.apply(to: display)
        XCTAssertEqual(PictureValues(display), original)
    }
}
