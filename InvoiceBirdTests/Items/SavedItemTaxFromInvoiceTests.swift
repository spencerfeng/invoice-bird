import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// The tax an autosaved item gets from its invoice, through the item sheet as the screen makes it, and the price it
/// then brings to others (DESIGN.md, Settings › Items).
@MainActor
struct SavedItemTaxFromInvoiceTests {
    private func business(in store: ModelContainer) -> (BusinessProfile, TaxRate) {
        let profile = BusinessProfile(name: "Feng Design")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(profile)
        store.mainContext.insert(gst)
        profile.defaultTaxRate = gst
        return (profile, gst)
    }

    private func editor(
        _ mode: AmountsAre,
        _ settings: BusinessProfile,
        in store: ModelContainer,
    ) -> InvoiceEditorModel {
        let editor = InvoiceEditorModel(
            context: store.mainContext, settings: settings, today: day(2026, 12, 7), calendar: sydney,
        )
        let client = Client(name: "Bob")
        store.mainContext.insert(client)
        editor.client = client
        editor.amountsAre = mode
        return editor
    }

    private func sheet(_ editor: InvoiceEditorModel, line: InvoiceEditorModel.Line? = nil) throws -> ItemEditModel {
        try ItemEditModel(
            line: line,
            rates: editor.taxRates,
            defaultRate: editor.defaultTaxRate,
            savedItems: editor.savedItems,
            amountsAre: editor.amountsAre,
            currency: #require(editor.currency),
            locale: Locale(identifier: "en_AU"),
        )
    }

    private func typed(_ editor: InvoiceEditorModel, picking rate: TaxRate?? = nil) throws -> InvoiceEditorModel.Line {
        let sheet = try sheet(editor)
        sheet.name = "Hosting"
        sheet.unitPrice = "120"
        if let rate {
            sheet.taxRate = rate
        }
        return try #require(sheet.makeLine())
    }

    @Test(arguments: [AmountsAre.exclusive, .inclusive])
    func `one from an invoice with tax is ticked when that invoice's amounts include it`(mode: AmountsAre) throws {
        let store = try emptyStore()
        let (settings, gst) = business(in: store)
        let editor = editor(mode, settings, in: store)
        try editor.upsert(typed(editor))
        try editor.save()
        let item = try #require(editor.savedItems.first)
        let form = SavedItemEditModel(item: item, settings: settings, context: store.mainContext)
        #expect(form.includesTax == (mode == .inclusive))
        #expect(form.taxRate === gst)
        #expect(item.unitPrice == 120)
    }

    @Test(arguments: [AmountsAre.exclusive, .inclusive], [false, true])
    func `picking No tax on a line sticks, even if the invoice is then switched to No tax`(
        mode: AmountsAre,
        isSwitched: Bool,
    ) throws {
        let store = try emptyStore()
        let (settings, gst) = business(in: store)
        let editor = editor(mode, settings, in: store)
        try editor.upsert(typed(editor, picking: .some(nil)))
        if isSwitched {
            editor.amountsAre = .noTax
        }
        try editor.save()
        let item = try #require(editor.savedItems.first)
        #expect(item.unitPrice == 120)
        #expect(item.rate(default: gst) == nil)
        let form = SavedItemEditModel(item: item, settings: settings, context: store.mainContext)
        #expect(form.taxRateTitle == "No tax")
        #expect(form.includesTax == false)
    }

    @Test func `a new line on a No tax invoice says nothing, until it's edited with the tax showing`() throws {
        let store = try emptyStore()
        let (settings, gst) = business(in: store)
        let quiet = editor(.noTax, settings, in: store)
        try quiet.upsert(typed(quiet))
        #expect(quiet.lines[0].taxRate === gst, "ready if the invoice is switched")
        try quiet.save()
        let item = try #require(quiet.savedItems.first)
        #expect(item.isTaxUnsaid)
        #expect(item.unitPrice == 120)
        store.mainContext.delete(item)

        let edited = editor(.noTax, settings, in: store)
        try edited.upsert(typed(edited))
        edited.amountsAre = .exclusive
        let again = try sheet(edited, line: edited.lines[0])
        again.taxRate = nil
        try edited.upsert(#require(again.makeLine()))
        edited.amountsAre = .noTax
        try edited.save()
        #expect(edited.savedItems.map(\.isTaxUnsaid) == [false])
    }

    /// Nobody chose No tax, so it takes the default rate once there is one. An inclusive price can't: it would grow.
    @Test(arguments: [(AmountsAre.exclusive, true), (.inclusive, false), (.noTax, true)])
    func `with no rates to pick from, the tax is never said unless the price includes it`(
        mode: AmountsAre,
        isUnsaid: Bool,
    ) throws {
        let store = try emptyStore()
        let (settings, gst) = business(in: store)
        store.mainContext.delete(gst)
        try store.mainContext.save()
        let editor = editor(mode, settings, in: store)
        try editor.upsert(typed(editor))
        try editor.save()
        let item = try #require(editor.savedItems.first)
        #expect(item.unitPrice == 120)
        #expect(item.isTaxUnsaid == isUnsaid)

        let added = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(added)
        settings.defaultTaxRate = added
        for mode in [AmountsAre.exclusive, .inclusive] {
            let sheet = try sheet(self.editor(mode, settings, in: store))
            sheet.use(item)
            #expect(sheet.taxRate === (isUnsaid ? added : nil))
            #expect(sheet.unitPrice == (isUnsaid && mode == .inclusive ? "132" : "120"))
        }
    }

    @Test func `an item without tax stays No tax when a rate was on offer, even with no default rate`() throws {
        let store = try emptyStore()
        let (settings, gst) = business(in: store)
        settings.defaultTaxRate = nil
        let editor = editor(.exclusive, settings, in: store)
        try editor.upsert(typed(editor))
        try editor.save()
        #expect(editor.savedItems.map(\.isTaxUnsaid) == [false])
        #expect(editor.savedItems.first?.rate(default: gst) == nil)
    }

    @Test func `a line added while the invoice was No tax keeps the rate it's then charged`() throws {
        let store = try emptyStore()
        let (settings, gst) = business(in: store)
        let editor = editor(.noTax, settings, in: store)
        try editor.upsert(typed(editor))
        editor.amountsAre = .exclusive
        try editor.save()
        #expect(editor.savedItems.map { $0.taxRate === gst } == [true])
        #expect(editor.savedItems.map(\.amountsAre) == [.exclusive])
    }

    @Test func `a rate of its own is kept on a No tax invoice`() throws {
        let store = try emptyStore()
        let (settings, _) = business(in: store)
        let free = TaxRate(name: "GST free", percent: 0)
        store.mainContext.insert(free)
        let editor = editor(.exclusive, settings, in: store)
        try editor.upsert(typed(editor, picking: free))
        editor.amountsAre = .noTax
        try editor.save()
        #expect(editor.savedItems.map { $0.taxRate === free } == [true])
    }

    @Test func `a saved item's tax goes with it to one saved under another name`() throws {
        let store = try emptyStore()
        let (settings, _) = business(in: store)
        let unsaid = savedItem("Hosting", 120, .noTax, in: store)
        let untaxed = savedItem("Permit", 120, in: store)
        let editor = editor(.noTax, settings, in: store)
        for (item, name) in [(unsaid, "Hosting 2"), (untaxed, "Permit 2")] {
            let sheet = try sheet(editor)
            sheet.use(item)
            sheet.name = name
            try editor.upsert(#require(sheet.makeLine()))
        }
        try editor.save()
        #expect(editor.savedItems.filter { $0.name.hasSuffix("2") }.map(\.isTaxUnsaid) == [true, false])
    }

    @Test(arguments: [
        (AmountsAre.exclusive, ["110", "121", "110"]), (.inclusive, ["100", "110", "100"]),
        (.noTax, ["110", "121", "110"]),
    ])
    func `it brings its price to each kind of invoice, without tax on a No tax one`(
        saved: AmountsAre,
        prices: [String],
    ) throws {
        let store = try emptyStore()
        let (settings, gst) = business(in: store)
        settings.defaultAmountsAre = .inclusive
        savedItem("Hosting", 110, saved, rate: saved == .noTax ? nil : gst, in: store)
        for (mode, price) in zip([AmountsAre.exclusive, .inclusive, .noTax], prices) {
            let sheet = try sheet(editor(mode, settings, in: store))
            sheet.name = "host"
            let suggestion = try #require(sheet.suggestions.first)
            #expect(suggestion.price == "$\(price).00")
            sheet.use(suggestion.item)
            #expect(sheet.unitPrice == price)
            #expect(sheet.amounts?.taxLabel == (mode == .noTax ? nil : "GST 10%"))
        }
    }

    @Test func `looking at a sent invoice's item and closing with ✓ changes nothing`() throws {
        let store = try emptyStore()
        let (settings, _) = business(in: store)
        let new = editor(.exclusive, settings, in: store)
        try new.upsert(typed(new))
        let line = try #require(try new.save().sortedItems.first)
        let opened = InvoiceEditorModel.Line(editing: line)
        #expect(try sheet(new, line: opened).makeLine() == opened)
    }
}
