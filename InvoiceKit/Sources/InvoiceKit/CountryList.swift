import Foundation

/// The country picker (board OnboardCountry): the iPhone's country first, then all by name with currency, searchable.
/// English names, the app's only language.
public struct CountryList: Sendable {
    public struct Country: Hashable, Sendable, Identifiable {
        /// ISO 3166, e.g. "AU".
        public let code: String
        public let name: String
        /// The currency label, or empty for a country without its own currency.
        public let currencyLabel: String

        public var id: String {
            code
        }
    }

    /// The region's country, or nil when the region isn't one.
    public let suggested: Country?
    public let all: [Country]

    public init(locale: Locale) {
        let english = Locale(identifier: "en")
        let countries = Locale.Region.isoRegions
            .map(\.identifier)
            .filter { $0.count == 2 && $0.allSatisfy(\.isLetter) }
            .compactMap { code -> Country? in
                guard let name = english.localizedString(forRegionCode: code) else { return nil }
                return Country(code: code, name: name, currencyLabel: Self.currencyLabel(for: code))
            }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        all = countries
        let home = RegionDefaults(locale: locale).countryCode
        suggested = countries.first { $0.code == home }
    }

    /// Countries whose name contains `text`, ignoring case and accents; everything for blank text.
    public func search(_ text: String) -> [Country] {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return all }
        return all.filter { $0.name.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil }
    }

    /// The country with this ISO code, or nil for none.
    public func country(code: String?) -> Country? {
        all.first { $0.code == code }
    }

    /// The country's currency label, or the bare `currencyCode` without a country or its own currency.
    public func currencyLabel(country code: String?, currencyCode: String) -> String {
        guard let label = country(code: code)?.currencyLabel, !label.isEmpty else { return currencyCode }
        return label
    }

    private static func currencyLabel(for countryCode: String) -> String {
        guard let currency = RegionDefaults.currencyCode(forCountry: countryCode) else { return "" }
        var components = Locale.Components(languageCode: "en")
        components.region = Locale.Region(countryCode)
        let symbol = Locale(components: components).currencySymbol ?? currency
        return symbol == currency ? currency : "\(currency) \(symbol)"
    }
}
