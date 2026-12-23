import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Settings › Items: the list and the item sheet.
@MainActor
struct SavedItemsModelTests {
    private let australia = Locale(identifier: "en_AU")

    private func profile(in store: ModelContainer, country: String = "AU") -> BusinessProfile {
        let profile = BusinessProfile(name: "Feng Design")
        profile.countryCode = country
        profile.currencyCode = "AUD"
        store.mainContext.insert(profile)
        return profile
    }

    @discardableResult
    private func rate(_ name: String = "GST", _ percent: Decimal = 10, in store: ModelContainer) -> TaxRate {
        let rate = TaxRate(name: name, percent: percent)
        store.mainContext.insert(rate)
        return rate
    }

    private func rows(
        _ settings: BusinessProfile,
        in store: ModelContainer,
        search: String = "",
    ) -> [SavedItemsModel.Row] {
        SavedItemsModel(settings: settings, context: store.mainContext, locale: australia)
            .rows(SavedItem.all(in: store.mainContext), search: search)
    }

    private func form(_ item: SavedItem?, _ settings: BusinessProfile, in store: ModelContainer) -> SavedItemEditModel {
        SavedItemEditModel(item: item, settings: settings, context: store.mainContext, locale: australia)
    }

    // MARK: The list

    @Test func `rows are A to Z, each with its price and tax`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let gst = rate(in: store)
        savedItem("web hosting", description: "One year", 240, rate: gst, in: store)
        savedItem("Brand design", 1980, .inclusive, rate: gst, in: store)
        savedItem("Permit", 120, in: store)
        savedItem(
            description: "Copy, per word",
            dec("0.125"),
            .inclusive,
            rate: rate("GST free", 0, in: store),
            in: store,
        )

        let rows = rows(settings, in: store)
        #expect(rows.map(\.title) == ["Brand design", "Copy, per word", "Permit", "web hosting"])
        #expect(rows.map(\.detail) == [nil, nil, nil, "One year"])
        #expect(rows.map(\.price) == ["$1,980.00", "$0.125", "$120.00", "$240.00"])
        #expect(rows.map(\.tax) == ["incl. GST 10%", "GST free", "No tax", "GST 10%"])
    }

    @Test func `search looks in names and descriptions`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        savedItem("Hosting", description: "Domain included", 240, in: store)
        savedItem("Logo", 500, in: store)
        #expect(rows(settings, in: store, search: "DOMAIN").map(\.title) == ["Hosting"])
        #expect(rows(settings, in: store, search: "logo").map(\.title) == ["Logo"])
        #expect(rows(settings, in: store, search: "plumbing").isEmpty)
    }

    @Test func `an archived rate is marked, and an item saved without tax shows the default rate it will get`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let old = rate("Old GST", 12, in: store)
        old.isArchived = true
        savedItem("A", 1, rate: old, in: store)
        savedItem("B", 1, .noTax, in: store)
        #expect(rows(settings, in: store).map(\.tax) == ["Old GST 12% (archived)", "No tax"])
        settings.defaultTaxRate = rate(in: store)
        #expect(rows(settings, in: store).map(\.tax) == ["Old GST 12% (archived)", "GST 10%"])
    }

    @Test func `a business that isn't registered sees each item's tax too, as its sheet says`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        settings.notRegistered = true
        let gst = rate(in: store)
        savedItem("A", 1, in: store)
        savedItem("B", 1, rate: gst, in: store)
        savedItem("C", 1, .inclusive, rate: gst, in: store)
        #expect(rows(settings, in: store).map(\.tax) == ["No tax", "GST 10%", "incl. GST 10%"])
    }

    @Test func `autosave starts on and the switch saves at once`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        #expect(settings.autosavesItems)
        try SavedItemsModel(settings: settings, context: store.mainContext).setAutosaves(false)
        #expect(settings.autosavesItems == false)
        #expect(store.mainContext.hasChanges == false)
    }
}

// MARK: The sheet

extension SavedItemsModelTests {
    @Test(arguments: [AmountsAre.exclusive, .inclusive], [false, true])
    func `a new item starts unticked with the default rate, whatever Settings' Amounts are and registration say`(
        amountsAre: AmountsAre,
        notRegistered: Bool,
    ) throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let gst = rate(in: store)
        settings.defaultTaxRate = gst
        settings.defaultAmountsAre = amountsAre
        settings.notRegistered = notRegistered
        let form = form(nil, settings, in: store)
        #expect(form.isNew)
        #expect(form.includesTaxLabel == "Price includes GST")
        #expect(form.includesTax == false)
        #expect(form.taxWord == "GST")
        #expect(form.taxRateTitle == "GST 10%")
        #expect(form.canSave == false)

        form.unitPrice = "240"
        #expect(form.canSave == false, "a name or a description is needed")
        form.name = " Hosting "
        let saved = try form.save(now: day(2026, 12, 7))
        #expect(saved.name == "Hosting")
        #expect(saved.unitPrice == 240)
        #expect(saved.amountsAre == .exclusive)
        #expect(saved.taxRate === gst)
        #expect(saved.lastUsedAt == day(2026, 12, 7))
        #expect(store.mainContext.hasChanges == false)
    }

    @Test func `ticking saves the price as including the rate, and unticking puts it on top`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let gst = rate(in: store)
        let item = savedItem("Hosting", 110, rate: gst, in: store)
        let tick = form(item, settings, in: store)
        tick.includesTax = true
        try tick.save()
        #expect(item.amountsAre == .inclusive)
        #expect(item.taxRate === gst)
        #expect(item.unitPrice == 110, "never converted")

        let untick = form(item, settings, in: store)
        #expect(untick.includesTax)
        untick.includesTax = false
        try untick.save()
        #expect(item.amountsAre == .exclusive)
        #expect(item.taxRate === gst)
    }

    @Test func `picking No tax unticks the box and turns it off, and is saved as picked`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let gst = rate(in: store)
        settings.defaultTaxRate = gst
        let item = savedItem("Hosting", 110, .inclusive, rate: gst, in: store)
        let unsaid = savedItem("Logo", 100, .noTax, in: store)
        for item in [item, unsaid] {
            let form = form(item, settings, in: store)
            form.taxRate = nil
            #expect(form.includesTax == false)
            #expect(form.canIncludeTax == false)
            #expect(form.taxRateTitle == "No tax")
            try form.save()
            #expect(item.amountsAre == .exclusive)
            #expect(item.rate(default: gst) == nil, "stays No tax")
        }
    }

    @Test func `another rate can be picked, and the item's own archived one stays listed`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let old = rate("Old GST", 12, in: store)
        old.isArchived = true
        rate("Unused", 9, in: store).isArchived = true
        let gst = rate(in: store)
        settings.defaultTaxRate = gst
        let item = savedItem("Hosting", 112, .inclusive, rate: old, in: store)
        let form = form(item, settings, in: store)
        #expect(form.taxRateTitle == "Old GST 12% (archived)")
        #expect(form.rates.map(\.choiceLabel) == ["GST 10%", "Old GST 12% (archived)"])
        try form.save()
        #expect(item.taxRate === old)

        form.taxRate = gst
        #expect(form.includesTax, "a different rate doesn't change what the price includes")
        try form.save()
        #expect(item.taxRate === gst)
        #expect(item.amountsAre == .inclusive)
    }

    @Test func `one whose tax was never said opens unticked with the default rate, and keeps that open`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        settings.defaultAmountsAre = .inclusive
        let gst = rate(in: store)
        let item = savedItem("Hosting", 100, .noTax, in: store)
        #expect(form(item, settings, in: store).taxRateTitle == "No tax")

        settings.defaultTaxRate = gst
        let words = form(item, settings, in: store)
        #expect(words.includesTax == false)
        #expect(words.taxRateTitle == "GST 10%")
        words.name = "Web hosting"
        words.unitPrice = "100.00"
        try words.save()
        #expect(item.isTaxUnsaid)
        #expect(rows(settings, in: store).map(\.tax) == ["GST 10%"])

        let price = form(item, settings, in: store)
        price.unitPrice = "120"
        try price.save()
        #expect(item.taxRate === gst)
        #expect(item.amountsAre == .exclusive)
    }

    @Test func `with no rates it's No tax until one is added and picked`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let form = form(nil, settings, in: store)
        #expect(form.rates.isEmpty)
        #expect(form.taxRateTitle == "No tax")
        #expect(form.canIncludeTax == false)

        let gst = rate(in: store)
        form.refreshRates()
        #expect(form.rates.map(\.choiceLabel) == ["GST 10%"])
        form.taxRate = gst
        form.includesTax = true
        store.mainContext.delete(gst)
        try store.mainContext.save()
        form.refreshRates()
        #expect(form.includesTax == false, "the picked rate was deleted")
        form.name = "Hosting"
        form.unitPrice = "240"
        let saved = try form.save()
        #expect(saved.taxRate == nil)
        #expect(saved.amountsAre == .exclusive)
    }

    @Test(arguments: [
        ("AU", "GST", "Price includes GST"), ("GB", "VAT", "Price includes VAT"),
        ("US", "Sales tax", "Price includes sales tax"), ("", "Tax", "Price includes tax"),
    ])
    func `the sheet uses the country's own tax word`(country: String, word: String, label: String) throws {
        let store = try emptyStore()
        let form = form(nil, profile(in: store, country: country), in: store)
        #expect(form.taxWord == word)
        #expect(form.includesTaxLabel == label)
    }

    @Test func `the price is checked as an invoice item's is`() throws {
        let store = try emptyStore()
        let form = form(nil, profile(in: store), in: store)
        form.description = "Copy, per word"
        form.unitPrice = "0.12345"
        form.priceEdited()
        #expect(form.priceError == nil, "not while typing")
        form.leftPrice()
        #expect(form.priceError == "Use up to 4 decimals.")
        #expect(form.canSave == false)
        #expect(throws: SavedItemEditModel.SaveError.incomplete) { try form.save() }
        form.unitPrice = "0.1234"
        form.priceEdited()
        #expect(form.priceError == nil)
        #expect(form.canSave)
    }

    @Test func `saving an item deleted meanwhile makes it again, and deleting it twice is fine`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let item = savedItem("Hosting", 240, in: store)
        try store.mainContext.save()
        let first = form(item, settings, in: store)
        let second = form(item, settings, in: store)
        try first.delete()
        try second.delete()
        #expect(SavedItem.all(in: store.mainContext).isEmpty)
        try second.save()
        #expect(SavedItem.all(in: store.mainContext).map(\.name) == ["Hosting"])
    }

    /// The list rebuilds an open sheet's model when the item goes, and reading a deleted one's unread values crashes.
    @Test func `the sheet's model can be made again for an item just deleted`() throws {
        let store = try diskStore()
        let other = ModelContext(store)
        other.insert(SavedItem(name: "Hosting", unitPrice: 240, taxRate: nil))
        try other.save()
        let settings = profile(in: store)
        let item = try #require(try store.mainContext.fetch(FetchDescriptor<SavedItem>()).first)
        store.mainContext.delete(item)
        try store.mainContext.save()

        let form = form(item, settings, in: store)
        #expect(form.isNew == false)
        #expect(form.name.isEmpty)
    }

    /// Deleted through another context, as iCloud does it: the item in hand doesn't say it's gone.
    @Test func `saving an item another iPhone deleted makes it again`() throws {
        let store = try diskStore()
        let settings = profile(in: store)
        let item = savedItem("Hosting", 240, in: store)
        try store.mainContext.save()
        let form = form(item, settings, in: store)
        form.unitPrice = "300"
        let other = ModelContext(store)
        try other.fetch(FetchDescriptor<SavedItem>()).forEach(other.delete)
        try other.save()

        try form.save()
        #expect(try ModelContext(store).fetch(FetchDescriptor<SavedItem>()).map(\.unitPrice) == [300])
    }
}
