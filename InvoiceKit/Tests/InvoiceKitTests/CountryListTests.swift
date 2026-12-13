import Foundation
@testable import InvoiceKit
import Testing

struct CountryListTests {
    @Test func `the iPhone's own country comes first`() {
        let list = CountryList(locale: australia)
        #expect(list.suggested?.code == "AU")
        #expect(list.suggested?.name == "Australia")
    }

    @Test func `a region that isn't a country suggests nothing`() {
        #expect(CountryList(locale: Locale(identifier: "en_001")).suggested == nil)
    }

    @Test func `every country is listed by name with its currency`() throws {
        let all = CountryList(locale: australia).all
        #expect(all.count > 190)
        #expect(all.map(\.name) == all.map(\.name).sorted { $0.localizedStandardCompare($1) == .orderedAscending })
        let byCode = Dictionary(all.map { ($0.code, $0) }) { first, _ in first }
        #expect(try #require(byCode["AU"]).currencyLabel == "AUD $")
        #expect(try #require(byCode["JP"]).currencyLabel == "JPY ¥")
        #expect(try #require(byCode["IN"]).currencyLabel == "INR ₹")
        #expect(try #require(byCode["GB"]).currencyLabel == "GBP £")
        #expect(!all.contains { $0.code == "150" || $0.code == "001" })
    }

    @Test func `search matches names ignoring case and accents`() {
        let list = CountryList(locale: australia)
        #expect(list.search("unit").map(\.code).contains("GB"))
        #expect(list.search("reunion").map(\.code) == ["RE"])
        #expect(list.search("  ").count == list.all.count)
    }

    @Test func `a country is found by its code`() {
        let list = CountryList(locale: australia)
        #expect(list.country(code: "NZ")?.name == "New Zealand")
        #expect(list.country(code: nil) == nil)
        #expect(list.country(code: "") == nil)
    }

    @Test func `the currency label falls back to the bare code where a country has none`() {
        let list = CountryList(locale: australia)
        #expect(list.currencyLabel(country: "AU", currencyCode: "AUD") == "AUD $")
        #expect(list.currencyLabel(country: "AQ", currencyCode: "USD") == "USD")
        #expect(list.currencyLabel(country: nil, currencyCode: "EUR") == "EUR")
    }
}
