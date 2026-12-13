/// The flag emoji for an ISO country code, e.g. "AU" → 🇦🇺; "" for anything that isn't two letters.
enum CountryFlag {
    static func emoji(for code: String) -> String {
        let letters = code.uppercased().unicodeScalars
        guard letters.count == 2, letters.allSatisfy({ ("A" ... "Z").contains($0) }) else { return "" }
        let base: UInt32 = 0x1F1E6 - 0x41
        return String(String.UnicodeScalarView(letters.compactMap { Unicode.Scalar(base + $0.value) }))
    }

    /// "🇦🇺 Australia".
    static func label(code: String, name: String) -> String {
        "\(emoji(for: code)) \(name)"
    }
}
