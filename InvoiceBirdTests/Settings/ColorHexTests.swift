@testable import Invoice_Bird
import InvoiceKit
import SwiftUI
import Testing

struct ColorHexTests {
    @Test func `a colour from the picker is stored as sRGB hex`() {
        #expect(Color(red: 0, green: 0.5, blue: 1).hex == "#0080FF")
        #expect(Color(red: 0.0588, green: 0.4627, blue: 0.4314).hex == "#0F766E")
        #expect(Color.white.hex == "#FFFFFF")
    }

    @Test func `a wide-gamut colour from the picker is brought into sRGB, never past its ends`() {
        let p3Red = Color(.displayP3, red: 1, green: 0, blue: 0)
        let hex = p3Red.hex
        #expect(hex.hasPrefix("#FF"), "P3's red is at least as red as sRGB's")
        #expect(AccentColor(hex: hex) != nil)
        #expect(Color(.sRGB, red: 1.2, green: -0.1, blue: 0.5).hex == "#FF0080", "extended values are clamped")
    }
}
