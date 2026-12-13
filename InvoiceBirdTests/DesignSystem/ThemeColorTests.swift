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

    static let statusColors: [(InvoiceStatus, String, String)] = [
        (.draft, "#6B7280", "#9CA3AF"),
        (.sent, "#2563EB", "#60A5FA"),
        (.overdue, "#C2410C", "#FB923C"),
        (.paid, "#15803D", "#2DD4BF"),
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
}
