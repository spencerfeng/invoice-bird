import Foundation

/// A template's accent colour (DESIGN.md, Template and colour): five presets or any custom colour, stored as hex.
/// The PDF prints it on white paper, so a colour too light to read there (contrast under 3:1) is darkened for
/// text and rules, keeping its hue.
public struct AccentColor: Hashable, Sendable {
    public let red: Int
    public let green: Int
    public let blue: Int
    /// "Ink", "Blue"…; nil for a custom colour.
    public let name: String?

    public static let ink = AccentColor(
        name: String(localized: "Ink", bundle: .module, comment: "An accent colour's name, read by VoiceOver"),
        red: 0x14,
        green: 0x17,
        blue: 0x1F,
    )
    public static let presets: [AccentColor] = [
        .ink,
        AccentColor(
            name: String(localized: "Blue", bundle: .module, comment: "An accent colour's name, read by VoiceOver"),
            red: 0x24,
            green: 0x57,
            blue: 0xD6,
        ),
        AccentColor(
            name: String(localized: "Teal", bundle: .module, comment: "An accent colour's name, read by VoiceOver"),
            red: 0x0F,
            green: 0x76,
            blue: 0x6E,
        ),
        AccentColor(
            name: String(localized: "Plum", bundle: .module, comment: "An accent colour's name, read by VoiceOver"),
            red: 0x7E,
            green: 0x22,
            blue: 0xCE,
        ),
        AccentColor(
            name: String(localized: "Rust", bundle: .module, comment: "An accent colour's name, read by VoiceOver"),
            red: 0xB4,
            green: 0x41,
            blue: 0x0C,
        ),
    ]

    /// The colour a "#RRGGBB" (or "RRGGBB") string names, matched to a preset's name when it is one.
    public init?(hex: String) {
        let digits = hex.trimmingCharacters(in: .whitespaces).uppercased().replacing("#", with: "")
        guard digits.count == 6, let value = Int(digits, radix: 16) else { return nil }
        let (red, green, blue) = ((value >> 16) & 0xFF, (value >> 8) & 0xFF, value & 0xFF)
        let preset = Self.presets.first { $0.red == red && $0.green == green && $0.blue == blue }
        self.init(name: preset?.name, red: red, green: green, blue: blue)
    }

    private init(name: String?, red: Int, green: Int, blue: Int) {
        self.name = name
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Settings' or a sent invoice's stored colour; nil or unreadable is Ink.
    public static func stored(_ hex: String?) -> AccentColor {
        hex.flatMap(AccentColor.init(hex:)) ?? .ink
    }

    public var hex: String {
        String(format: "#%02X%02X%02X", red, green, blue)
    }

    /// WCAG contrast ratio against white paper (1 to 21).
    public var contrastOnWhite: Double {
        1.05 / (luminance + 0.05)
    }

    /// The colour the PDF prints: this one, or, under 3:1 on white, the same hue darkened just enough to reach it.
    public var printable: AccentColor {
        darkened(toContrast: Self.minimumContrast)
    }

    /// The colour of a band with small white text on it (the Modern and Bold headers): darkened to 4.5:1, the
    /// contrast small type needs.
    public var behindWhiteText: AccentColor {
        darkened(toContrast: Self.smallTextContrast)
    }

    /// This colour, or the same hue darkened just enough to reach `contrast` against white.
    private func darkened(toContrast contrast: Double) -> AccentColor {
        guard contrastOnWhite < contrast else { return self }
        // Find the lightest scale of the colour that still reads.
        var low = 0.0
        var high = 1.0
        for _ in 0 ..< 24 {
            let mid = (low + high) / 2
            if scaled(by: mid).contrastOnWhite >= contrast {
                low = mid
            } else {
                high = mid
            }
        }
        return scaled(by: low)
    }

    static let smallTextContrast = 4.5
    static let minimumContrast = 3.0

    private func scaled(by factor: Double) -> AccentColor {
        AccentColor(
            name: nil,
            red: Int((Double(red) * factor).rounded(.down)),
            green: Int((Double(green) * factor).rounded(.down)),
            blue: Int((Double(blue) * factor).rounded(.down)),
        )
    }

    /// WCAG relative luminance.
    private var luminance: Double {
        func channel(_ value: Int) -> Double {
            let srgb = Double(value) / 255
            return srgb <= 0.039_28 ? srgb / 12.92 : pow((srgb + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(red) + 0.7152 * channel(green) + 0.0722 * channel(blue)
    }
}
