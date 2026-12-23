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
        #expect(model.amountsChoices.map(\.title) == ["Exclusive of tax", "Inclusive of tax"])
        #expect(model.amountsAre.title == "Exclusive of tax")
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

        try model.setAmountsAre(.inclusive)
        try model.setDefaultRate(free)
        #expect(store.mainContext.hasChanges == false)
        let taxed = try Invoice.makeNew(
            in: store.mainContext,
            settings: profile,
            today: day(2026, 12, 15),
            calendar: sydney,
        )
        #expect(taxed.amountsAre == .inclusive)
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

    @Test func `not registered puts a note in place of the defaults, and turning it off brings them back`() throws {
        let store = try emptyStore()
        let (profile, _, _) = boardTax(in: store)
        let model = TaxSettingsModel(settings: profile, context: store.mainContext)
        try model.setAmountsAre(.inclusive)
        #expect(model.notRegisteredNote == nil)

        try model.setNotRegistered(true)
        #expect(
            model.notRegisteredNote == "New invoices start with No tax. You can still change this on any invoice."
        )
        #expect(model.rates.map(\.name) == ["GST", "GST free", "Overseas clients"], "items can still use them")

        try model.setNotRegistered(false)
        #expect(model.notRegisteredNote == nil)
        #expect(model.amountsAre.title == "Inclusive of tax")
        #expect(model.defaultRateTitle == "GST 10%")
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
