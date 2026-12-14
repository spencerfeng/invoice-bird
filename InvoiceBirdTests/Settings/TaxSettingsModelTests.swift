import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Settings › Tax (board TaxSettings): the country, Not registered, the defaults for new invoices and the rates.
@MainActor
struct TaxSettingsModelTests {
    /// The board's rates: GST 10% (the default), GST free, Overseas clients, and an archived Old rate.
    private func boardTax(in store: ModelContainer) -> (BusinessProfile, gst: TaxRate, old: TaxRate) {
        let profile = BusinessProfile(name: "Feng Design Studio")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        let gst = TaxRate(name: "GST", percent: 10)
        gst.createdAt = day(2026, 12, 1)
        let free = TaxRate(name: "GST free", percent: 0)
        free.createdAt = day(2026, 12, 2)
        let overseas = TaxRate(name: "Overseas clients", percent: 0)
        overseas.createdAt = day(2026, 12, 3)
        let old = TaxRate(name: "Old rate", percent: 12.5)
        old.isArchived = true
        [gst, free, overseas, old].forEach(store.mainContext.insert)
        profile.defaultTaxRate = gst
        store.mainContext.insert(profile)
        return (profile, gst, old)
    }

    @Test func `the screen reads like the board`() throws {
        let store = try emptyStore()
        let (profile, _, _) = boardTax(in: store)
        let model = TaxSettingsModel(settings: profile, context: store.mainContext)

        #expect(model.country == "🇦🇺 Australia")
        #expect(model.notRegisteredLabel == "I'm not registered for GST")
        #expect(model.pricesChoices.map(\.title) == ["Plus GST", "Including GST"])
        #expect(model.pricesAre.title == "Plus GST")
        #expect(model.defaultRateTitle == "GST 10%")
        #expect(model.rates.map(\.name) == ["GST", "GST free", "Overseas clients"])
        #expect(model.rates.map(\.parts.summary) == ["GST 10%", "GST free 0%", "Overseas clients 0%"])
        #expect(model.archived.map(\.name) == ["Old rate"])
    }

    @Test func `the defaults and Not registered change new invoices, saved at once`() throws {
        let store = try emptyStore()
        let (profile, _, _) = boardTax(in: store)
        let model = TaxSettingsModel(settings: profile, context: store.mainContext)
        let free = try #require(model.rates.first { $0.name == "GST free" })

        try model.setPricesAre(.inclusive)
        try model.setDefaultRate(free)
        #expect(profile.defaultAmountsAre == .inclusive)
        #expect(model.defaultRateTitle == "GST free 0%")

        try model.setNotRegistered(true)
        #expect(store.mainContext.hasChanges == false)
        let invoice = try Invoice.makeNew(
            in: store.mainContext,
            settings: profile,
            today: day(2026, 12, 15),
            calendar: sydney,
        )
        #expect(invoice.amountsAre == .noTax)
    }

    @Test func `an archived rate can be restored, and the default menu offers only live rates`() throws {
        let store = try emptyStore()
        let (profile, gst, old) = boardTax(in: store)
        let model = TaxSettingsModel(settings: profile, context: store.mainContext)
        #expect(model.rates.contains(old) == false)

        try model.restore(old)
        #expect(old.isArchived == false)
        #expect(model.rates.last == old)
        #expect(model.archived.isEmpty)

        _ = try gst.remove(from: store.mainContext)
        #expect(model.defaultRateTitle == "Choose a rate")
    }

    @Test func `without a country it says Choose country`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design Studio")
        store.mainContext.insert(profile)
        #expect(TaxSettingsModel(settings: profile, context: store.mainContext).country == "Choose country")
    }
}
