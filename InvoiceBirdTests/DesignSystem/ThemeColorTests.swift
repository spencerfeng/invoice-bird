@testable import Invoice_Bird
import InvoiceKit
import Testing
import UIKit

/// Colours from the asset catalog, resolved the way the screen would draw them in light and dark mode.
struct ThemeColorTests {
    @Test(arguments: [(UIUserInterfaceStyle.light, "#0F766E"), (.dark, "#5EEAD4")])
    func `the accent is the design's teal in each mode`(style: UIUserInterfaceStyle, hex: String) {
        let accent = UIColor(resource: .accent)
        #expect(accent.hex(in: style) == hex)
    }

    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func `text and icons on the accent are readable in each mode`(style: UIUserInterfaceStyle) {
        let contrast = UIColor(resource: .onAccent).contrast(with: UIColor(resource: .accent), in: style)
        #expect(contrast >= 4.5, "Contrast \(contrast):1 is below 4.5:1")
    }

    /// The design canvas's palette (Invoice Bird design, every board's `t` tokens), light and dark.
    static let surfaces: [(ColorResource, String, String)] = [
        (.screenBackground, "#F4F6F9", "#0D1117"),
        (.card, "#FFFFFF", "#161B24"),
        (.line, "#E3E7EE", "#252C38"),
        (.secondaryText, "#5B6576", "#9AA4B5"),
        (.field, "#E9EDF2", "#1C2230"),
        (.danger, "#B42318", "#F87171"),
    ]

    @Test(arguments: surfaces)
    func `the shared colours match the design in each mode`(resource: ColorResource, light: String, dark: String) {
        let color = UIColor(resource: resource)
        #expect(color.hex(in: .light) == light)
        #expect(color.hex(in: .dark) == dark)
    }

    static let statusColors: [(InvoiceStatus, String, String)] = [
        (.draft, "#5B6576", "#9AA4B5"),
        (.sent, "#1D4ED8", "#60A5FA"),
        (.overdue, "#C2410C", "#FDBA74"),
        (.paid, "#047857", "#5EEAD4"),
        (.void, "#D1D5DB", "#4B5563"),
    ]

    @Test(arguments: statusColors)
    func `each status has its own colour bar in each mode`(status: InvoiceStatus, light: String, dark: String) {
        let color = UIColor(resource: StatusStyle.colorResource(for: status))
        #expect(color.hex(in: .light) == light)
        #expect(color.hex(in: .dark) == dark)
    }
}

extension UIColor {
    /// "#RRGGBB" for the colour as drawn in `style`.
    func hex(in style: UIUserInterfaceStyle) -> String {
        let resolved = resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
        return String(
            format: "#%02X%02X%02X",
            Int((red * 255).rounded()),
            Int((green * 255).rounded()),
            Int((blue * 255).rounded()),
        )
    }

    /// WCAG contrast ratio between this colour and `other`, both as drawn in `style`.
    func contrast(with other: UIColor, in style: UIUserInterfaceStyle) -> Double {
        func luminance(_ color: UIColor) -> Double {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(
                &red,
                green: &green,
                blue: &blue,
                alpha: &alpha,
            )
            let linear = [red, green, blue].map { channel -> Double in
                let value = Double(channel)
                return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
        }
        let (lighter, darker) = (max(luminance(self), luminance(other)), min(luminance(self), luminance(other)))
        return (lighter + 0.05) / (darker + 0.05)
    }
}
