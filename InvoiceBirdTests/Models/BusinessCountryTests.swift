@testable import Invoice_Bird
import SwiftData
import Testing

@MainActor
struct BusinessCountryTests {
    @Test func `the country picked in setup sets the currency and paper size`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Maple Design")
        store.mainContext.insert(profile)

        profile.setCountryInSetup("ca")
        #expect(profile.countryCode == "CA")
        #expect(profile.currencyCode == "CAD")
        #expect(profile.paperSize == .letter)
    }

    @Test func `changing country later changes the currency but keeps paper size and rates`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(profile)
        store.mainContext.insert(gst)
        profile.defaultTaxRate = gst
        profile.setCountryInSetup("AU")

        profile.setCountry("US")
        #expect(profile.countryCode == "US")
        #expect(profile.currencyCode == "USD")
        #expect(profile.paperSize == .a4)
        #expect(profile.defaultTaxRate === gst)
        #expect(try store.mainContext.fetch(FetchDescriptor<TaxRate>()).map(\.name) == ["GST"])
    }

    @Test func `a country without a known currency keeps the current one`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)
        profile.setCountryInSetup("AU")
        profile.setCountry("AQ")
        #expect(profile.countryCode == "AQ")
        #expect(profile.currencyCode == "AUD")
    }
}
