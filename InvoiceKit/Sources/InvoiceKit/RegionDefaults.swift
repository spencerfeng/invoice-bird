import Foundation

/// Where setup starts: the country from the iPhone's region and the currency from its currency setting. No
/// location permission. The user can change both.
public struct RegionDefaults: Hashable, Sendable {
    /// ISO 3166 code, e.g. "AU".
    public let countryCode: String?
    /// ISO 4217 code, e.g. "AUD".
    public let currencyCode: String

    public init(locale: Locale) {
        // Regions like "001" (World) and "150" (Europe) are areas, not countries: leave the country to the user.
        countryCode = locale.region.map(\.identifier).flatMap { code in
            code.count == 2 && code.allSatisfy(\.isLetter) ? code : nil
        }
        currencyCode = locale.currency.flatMap { Self.realCurrency($0.identifier) } ?? "USD"
    }

    /// The currency a business in `countryCode` usually invoices in, e.g. "EUR" for "DE", or nil for an unknown
    /// country. Used when the user changes their country.
    public static func currencyCode(forCountry countryCode: String) -> String? {
        let code = countryCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard code.count == 2 else { return nil }
        var components = Locale.Components(languageCode: "en")
        components.region = Locale.Region(code)
        return Locale(components: components).currency.flatMap { realCurrency($0.identifier) }
    }

    /// `code`, unless it is ISO 4217's "XXX" ("no currency"), which places like Antarctica report.
    private static func realCurrency(_ code: String) -> String? {
        code == "XXX" ? nil : code
    }
}
