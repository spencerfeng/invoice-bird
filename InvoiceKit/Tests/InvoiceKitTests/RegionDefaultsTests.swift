import Foundation
@testable import InvoiceKit
import Testing

struct RegionDefaultsTests {
    @Test(arguments: [
        ("en_AU", "AU", "AUD"),
        ("en_GB", "GB", "GBP"),
        ("en_CA", "CA", "CAD"),
        ("fr_CA", "CA", "CAD"),
        ("en_US", "US", "USD"),
    ])
    func `setup starts with the iPhone's country and currency`(locale: String, country: String, currency: String) {
        let defaults = RegionDefaults(locale: Locale(identifier: locale))
        #expect(defaults.countryCode == country)
        #expect(defaults.currencyCode == currency)
    }

    @Test(arguments: ["en_001", "en_150", "en"])
    func `a region that isn't a country gives no country`(locale: String) {
        #expect(RegionDefaults(locale: Locale(identifier: locale)).countryCode == nil)
    }

    @Test func `the iPhone's own currency setting wins when there is no country`() {
        let locale = Locale(identifier: "en_001@currency=EUR")
        #expect(RegionDefaults(locale: locale).countryCode == nil)
        #expect(RegionDefaults(locale: locale).currencyCode == "EUR")
    }

    @Test func `with no country and no currency, USD`() {
        #expect(RegionDefaults(locale: Locale(identifier: "en")).currencyCode == "USD")
    }

    @Test(arguments: [
        ("AU", "AUD"),
        ("DE", "EUR"),
        ("IN", "INR"),
        ("JP", "JPY"),
        ("gb", "GBP"),
        ("XX", nil),
        ("", nil)
    ] as [(String, String?)])
    func `each country has its own currency`(country: String, currency: String?) {
        #expect(RegionDefaults.currencyCode(forCountry: country) == currency)
    }

    @Test func `a country with no currency of its own gives none, not XXX`() {
        #expect(RegionDefaults.currencyCode(forCountry: "AQ") == nil)
        #expect(RegionDefaults(locale: Locale(identifier: "en_AQ")).currencyCode == "USD")
    }
}
