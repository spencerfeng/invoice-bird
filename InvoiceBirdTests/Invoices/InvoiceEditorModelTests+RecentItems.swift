import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// A recent item's price is worked out for the open invoice's Amounts are and the tax the new item gets.
extension InvoiceEditorModelTests {
    private struct Source {
        var mode: AmountsAre
        var price: Decimal
        var quantity: Decimal = 1
        var isSent = false
    }

    private func rate(_ name: String = "GST", _ percent: Decimal = 10, in store: ModelContainer) throws -> TaxRate {
        let rate = TaxRate(name: name, percent: percent)
        store.mainContext.insert(rate)
        try store.mainContext.save()
        return rate
    }

    /// Saves an earlier invoice with one "Work" line; returns an open one in `mode`.
    private func editor(
        in mode: AmountsAre,
        after source: Source,
        rate: TaxRate?,
        store: ModelContainer,
    ) throws -> InvoiceEditorModel {
        let earlier = newEditor(in: store)
        earlier.client = client(in: store)
        earlier.amountsAre = source.mode
        earlier.lines = [line("Work", source.quantity, source.price, rate: rate)]
        let saved = try earlier.save(now: day(2026, 12, 1))
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        if source.isSent {
            try saved.markSent(at: day(2026, 12, 1), settings: profile)
            try store.mainContext.save()
        }
        let open = InvoiceEditorModel(
            context: store.mainContext, settings: profile, today: day(2026, 12, 7), calendar: sydney,
        )
        open.amountsAre = mode
        return open
    }

    /// The Add Item sheet after tapping the chip.
    private func pickedSheet(in editor: InvoiceEditorModel) throws -> ItemEditModel {
        let sheet = try ItemEditModel(
            line: nil,
            rates: editor.taxRates,
            defaultRate: editor.defaultTaxRate,
            amountsAre: editor.amountsAre,
            currency: #require(editor.currency),
            locale: Locale(identifier: "en_AU"),
        )
        try sheet.use(#require(editor.recentItems().first))
        return sheet
    }

    private func decimal(_ text: String) throws -> Decimal {
        try #require(Decimal(string: text))
    }

    @Test(arguments: [
        (AmountsAre.exclusive, AmountsAre.exclusive, "100", "100"),
        (.exclusive, .inclusive, "100", "110"),
        (.exclusive, .noTax, "100", "100"),
        (.inclusive, .exclusive, "110", "100"),
        (.inclusive, .inclusive, "110", "110"),
        (.inclusive, .noTax, "110", "100"),
        (.noTax, .exclusive, "100", "100"),
        (.noTax, .inclusive, "100", "110"),
        (.noTax, .noTax, "100", "100"),
    ])
    func `a recent item's price follows the open invoice's Amounts are`(
        from: AmountsAre,
        to: AmountsAre,
        price: String,
        expected: String,
    ) throws {
        let store = try emptyStore()
        let gst = try rate(in: store)
        let editor = try editor(in: to, after: Source(mode: from, price: decimal(price)), rate: gst, store: store)

        let sheet = try pickedSheet(in: editor)

        #expect(sheet.unitPrice == expected)
        #expect(sheet.quantity == "1")
        #expect(sheet.taxRate === gst)
        #expect(sheet.makeLine()?.unitPrice == Decimal(string: expected))
    }

    @Test func `a converted source price is copied exactly in its own mode, and comes to 100 inclusive`() throws {
        for (mode, expected) in [(AmountsAre.exclusive, "90.909"), (.noTax, "90.909"), (.inclusive, "100")] {
            let store = try emptyStore()
            let source = try Source(mode: .exclusive, price: decimal("90.909"), quantity: 10)
            let editor = try editor(in: mode, after: source, rate: rate(in: store), store: store)
            #expect(try pickedSheet(in: editor).unitPrice == expected)
        }
    }

    @Test func `a quantity set after picking converts from the source's price`() throws {
        let store = try emptyStore()
        let editor = try editor(
            in: .exclusive, after: Source(mode: .inclusive, price: 100), rate: rate(in: store), store: store,
        )
        let sheet = try pickedSheet(in: editor)
        #expect(sheet.unitPrice == "90.91")

        sheet.quantity = "10"

        #expect(sheet.unitPrice == "90.909")
        #expect(sheet.amounts?.total == "$1,000.00")
        try editor.upsert(#require(sheet.makeLine()))
        editor.amountsAre = .inclusive
        #expect(editor.lines[0].unitPrice == 100)
        editor.amountsAre = .noTax
        #expect(editor.lines[0].unitPrice == Decimal(string: "90.909"))
    }

    @Test func `a price typed after picking is the new typed one`() throws {
        let store = try emptyStore()
        let editor = try editor(
            in: .exclusive, after: Source(mode: .inclusive, price: 110), rate: rate(in: store), store: store,
        )
        let sheet = try pickedSheet(in: editor)
        sheet.unitPrice = "50"
        sheet.quantity = "3"
        #expect(sheet.unitPrice == "50")
        try editor.upsert(#require(sheet.makeLine()))
        editor.amountsAre = .inclusive
        #expect(editor.lines[0].unitPrice == 55)
    }

    @Test(arguments: [
        (AmountsAre.inclusive, "112", AmountsAre.exclusive, "100"),
        (.inclusive, "112", .inclusive, "110"),
        (.inclusive, "112", .noTax, "100"),
        (.exclusive, "100", .inclusive, "110"),
        (.exclusive, "100", .exclusive, "100"),
    ])
    func `an archived rate's item keeps its price before tax and takes the picked rate`(
        from: AmountsAre,
        price: String,
        to: AmountsAre,
        expected: String,
    ) throws {
        let store = try emptyStore()
        let old = try rate("Old GST", 12, in: store)
        let gst = try rate(in: store)
        let editor = try editor(in: to, after: Source(mode: from, price: decimal(price)), rate: old, store: store)
        #expect(try old.remove(from: store.mainContext) == .archived)
        editor.settings.defaultTaxRate = gst

        let sheet = try pickedSheet(in: editor)

        #expect(sheet.taxRate === gst)
        #expect(sheet.unitPrice == expected)
        try editor.upsert(#require(sheet.makeLine()))
        editor.amountsAre = .inclusive
        #expect(editor.lines[0].unitPrice == 110)
        editor.amountsAre = .exclusive
        #expect(editor.lines[0].unitPrice == 100)
    }

    @Test func `an archived rate's item after a No tax one takes the default rate, or the one the user picked`() throws {
        let store = try emptyStore()
        let old = try rate("Old GST", 12, in: store)
        let gst = try rate(in: store)
        let export = try rate("Export", 5, in: store)
        old.isArchived = true
        let sheet = try ItemEditModel(
            line: nil,
            rates: [gst, export],
            defaultRate: gst,
            amountsAre: .exclusive,
            currency: #require(Currency(code: "AUD")),
            locale: Locale(identifier: "en_AU"),
        )
        let permit = InvoiceEditorModel.RecentItem(description: "Permit", unitPrice: 120, taxParts: nil, taxRate: nil)
        let consulting = InvoiceEditorModel.RecentItem(
            description: "Consulting", unitPrice: 112, amountsAre: .inclusive, taxParts: old.parts, taxRate: old,
        )

        sheet.use(permit)
        #expect(sheet.taxRate == nil)
        sheet.use(consulting)
        #expect(sheet.taxRate === gst)
        #expect(sheet.unitPrice == "100")

        sheet.taxRate = export
        sheet.use(permit)
        sheet.use(consulting)
        #expect(sheet.taxRate === export)
    }

    @Test func `an archived rate with the same percent copies the price exactly`() throws {
        let store = try emptyStore()
        let old = try rate("Old GST", in: store)
        let editor = try editor(
            in: .inclusive, after: Source(mode: .inclusive, price: decimal("60")), rate: old, store: store,
        )
        #expect(try old.remove(from: store.mainContext) == .archived)
        editor.settings.defaultTaxRate = try rate(in: store)
        #expect(try pickedSheet(in: editor).unitPrice == "60")
    }

    /// $0.14 a word including 12% is $0.125 before tax, which only shows once there are enough words.
    @Test func `a price under a cent keeps its decimals when the rate changes`() throws {
        let store = try emptyStore()
        let old = try rate("Old GST", 12, in: store)
        let source = try Source(mode: .inclusive, price: decimal("0.14"), quantity: 1000)
        let editor = try editor(in: .exclusive, after: source, rate: old, store: store)
        #expect(try old.remove(from: store.mainContext) == .archived)
        editor.settings.defaultTaxRate = try rate(in: store)
        let sheet = try pickedSheet(in: editor)
        #expect(sheet.unitPrice == "0.12")
        sheet.quantity = "1000"
        #expect(sheet.unitPrice == "0.125")
    }

    @Test(arguments: [(AmountsAre.exclusive, "100"), (.inclusive, "110"), (.noTax, "100")])
    func `an item from an invoice without tax takes the default rate on top`(
        mode: AmountsAre,
        expected: String,
    ) throws {
        let store = try emptyStore()
        let editor = try editor(in: mode, after: Source(mode: .noTax, price: 100), rate: nil, store: store)
        let gst = try rate(in: store)
        editor.settings.defaultTaxRate = gst

        let sheet = try pickedSheet(in: editor)

        #expect(sheet.taxRate === gst)
        #expect(sheet.unitPrice == expected)
    }

    @Test(arguments: [AmountsAre.exclusive, .inclusive, .noTax], [AmountsAre.exclusive, .inclusive, .noTax])
    func `an item with no tax or a 0 percent rate never changes price`(from: AmountsAre, to: AmountsAre) throws {
        for percent in [Decimal?.none, 0] {
            let store = try emptyStore()
            let free = try percent.map { try rate("GST free", $0, in: store) }
            let source = try Source(mode: from, price: decimal("33.333"), quantity: 3)
            let editor = try editor(in: to, after: source, rate: free, store: store)
            let sheet = try pickedSheet(in: editor)
            #expect(sheet.unitPrice == "33.333")
            #expect(sheet.taxRate === free)
        }
    }

    @Test(arguments: [(AmountsAre.inclusive, "120"), (.exclusive, "100"), (.noTax, "100")])
    func `a sent invoice's price is read with the tax it was sent with, not the rate now`(
        mode: AmountsAre,
        expected: String,
    ) throws {
        let store = try emptyStore()
        let gst = try rate(in: store)
        let source = Source(mode: .inclusive, price: 110, isSent: true)
        let editor = try editor(in: mode, after: source, rate: gst, store: store)
        gst.percent = 20
        try store.mainContext.save()

        #expect(try pickedSheet(in: editor).unitPrice == expected)
        #expect(try store.mainContext.fetch(FetchDescriptor<LineItem>()).map(\.unitPrice) == [110])
    }

    @Test func `a two-part rate converts with both parts`() throws {
        for (from, price, to, expected) in [
            (AmountsAre.exclusive, "100", AmountsAre.inclusive, "114.98"),
            (.inclusive, "114.98", .exclusive, "100"),
            (.inclusive, "114.98", .inclusive, "114.98"),
        ] {
            let store = try emptyStore()
            let quebec = try rate(5, second: TaxComponent(name: "QST", percent: decimal("9.975")), in: store)
            let editor = try editor(
                in: to,
                after: Source(mode: from, price: decimal(price)),
                rate: quebec,
                store: store,
            )
            #expect(try pickedSheet(in: editor).unitPrice == expected)
        }
    }

    private func rate(_ percent: Decimal, second: TaxComponent, in store: ModelContainer) throws -> TaxRate {
        let made = try rate("GST", percent, in: store)
        made.secondPart = second
        try store.mainContext.save()
        return made
    }

    @Test func `picking another chip starts again from that one's price`() throws {
        let store = try emptyStore()
        let gst = try rate(in: store)
        let sheet = try ItemEditModel(
            line: nil,
            rates: [gst],
            defaultRate: gst,
            amountsAre: .exclusive,
            currency: #require(Currency(code: "AUD")),
            locale: Locale(identifier: "en_AU"),
        )
        sheet.use(.init(description: "A", unitPrice: 100, amountsAre: .inclusive, taxParts: gst.parts, taxRate: gst))
        sheet.quantity = "10"
        sheet.use(.init(description: "B", unitPrice: 40, amountsAre: .exclusive, taxParts: gst.parts, taxRate: gst))
        #expect(sheet.unitPrice == "40")
        sheet.quantity = "10"
        #expect(sheet.unitPrice == "40")
        #expect(sheet.makeLine()?.typedPrice == nil)
    }
}
