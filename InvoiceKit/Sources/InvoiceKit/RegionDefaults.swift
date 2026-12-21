import Foundation

/// Where setup starts: the region's country and the currency setting. No location permission; both changeable.
public struct RegionDefaults: Hashable, Sendable {
    /// ISO 3166 code, e.g. "AU".
    public let countryCode: String?
    /// ISO 4217 code.
    public let currencyCode: String

    public init(locale: Locale) {
        // Regions like "001" (World) and "150" (Europe) are areas, not countries: leave the country to the user.
        countryCode = locale.region.map(\.identifier).flatMap { code in
            code.count == 2 && code.allSatisfy(\.isLetter) ? code : nil
        }
        currencyCode = locale.currency.flatMap { Self.realCurrency($0.identifier) } ?? "USD"
    }

    /// The usual invoicing currency for `countryCode` ("EUR" for "DE"), or nil if unknown. Used when the country
    /// changes.
    public static func currencyCode(forCountry countryCode: String) -> String? {
        let code = countryCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard code.count == 2 else { return nil }
        var components = Locale.Components(languageCode: "en")
        components.region = Locale.Region(code)
        return Locale(components: components).currency.flatMap { realCurrency($0.identifier) }
    }

    /// `code`, unless it's XXX (no currency), which places like Antarctica report.
    private static func realCurrency(_ code: String) -> String? {
        code == "XXX" ? nil : code
    }
}
