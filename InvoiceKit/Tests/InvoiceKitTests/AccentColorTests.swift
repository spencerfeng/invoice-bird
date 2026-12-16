@testable import InvoiceKit
import Testing

struct AccentColorTests {
    @Test func `the five presets, Ink first`() {
        #expect(AccentColor.presets.map(\.name) == ["Ink", "Blue", "Teal", "Plum", "Rust"])
        #expect(AccentColor.presets.map(\.hex) == ["#14171F", "#2457D6", "#0F766E", "#7E22CE", "#B4410C"])
        #expect(AccentColor.ink.hex == "#14171F")
    }

    @Test func `a stored colour is read back, and anything unreadable is Ink`() {
        #expect(AccentColor(hex: "#0f766e")?.hex == "#0F766E")
        #expect(AccentColor(hex: "0F766E")?.hex == "#0F766E")
        #expect(AccentColor(hex: "teal") == nil)
        #expect(AccentColor.stored(nil) == .ink)
        #expect(AccentColor.stored("nonsense") == .ink)
    }

    @Test func `presets are dark enough to print as they are`() {
        for preset in AccentColor.presets {
            #expect(preset.printable == preset)
            #expect(preset.contrastOnWhite >= 3)
        }
    }

    @Test func `a colour too light for white paper is darkened just enough, keeping its hue`() throws {
        let butter = try #require(AccentColor(hex: "#FFE066"))
        #expect(butter.contrastOnWhite < 3)

        let printed = butter.printable
        #expect(printed.contrastOnWhite >= 3)
        #expect(printed.contrastOnWhite < 3.2)
        #expect(printed.red > printed.blue)
    }

    @Test func `under white text a colour is darkened to 4.5 to 1, enough for small type`() throws {
        let light = try #require(AccentColor(hex: "#FFE066"))
        let band = light.behindWhiteText
        #expect(band.contrastOnWhite >= 4.5)
        #expect(light.printable.contrastOnWhite < 4.5, "paper text and rules only need 3:1")
        for preset in AccentColor.presets {
            #expect(preset.behindWhiteText == preset, "every preset already reads under white text")
        }
    }
}
