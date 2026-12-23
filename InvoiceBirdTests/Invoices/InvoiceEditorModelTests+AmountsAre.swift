import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Switching Amounts are converts prices and keeps totals, as QuickBooks does.
extension InvoiceEditorModelTests {
    private var australia: Locale {
        Locale(identifier: "en_AU")
    }

    private func gst(in store: ModelContainer, _ percent: Decimal = 10) throws -> TaxRate {
        let rate = TaxRate(name: percent == 0 ? "GST free" : "GST", percent: percent)
        store.mainContext.insert(rate)
        try store.mainContext.save()
        return rate
    }

    private func itemSheet(_ line: InvoiceEditorModel.Line, in editor: InvoiceEditorModel) throws -> ItemEditModel {
        try ItemEditModel(
            line: line,
            rates: editor.taxRates,
            defaultRate: nil,
            amountsAre: editor.amountsAre,
            currency: #require(editor.currency),
            locale: australia,
        )
    }

    @Test func `switching converts prices with tax, keeps the total, and No tax drops the tax`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.lines = try [
            line("Plugin", 1, 40, rate: gst(in: store)),
            line("Hosting", 1, 128, rate: gst(in: store, 0)),
            line("Permit", 1, 120),
        ]
        #expect(editor.summary(locale: australia)?.total == "$292.00")

        editor.amountsAre = .inclusive
        #expect(editor.lines.map(\.unitPrice) == [44, 128, 120])
        #expect(editor.summary(locale: australia)?.total == "$292.00")

        editor.amountsAre = .noTax
        #expect(editor.lines.map(\.unitPrice) == [40, 128, 120])
        #expect(editor.summary(locale: australia)?.total == "$288.00")
        #expect(editor.lines[0].taxRate?.name == "GST")

        editor.amountsAre = .exclusive
        #expect(editor.lines.map(\.unitPrice) == [40, 128, 120])
        #expect(editor.summary(locale: australia)?.total == "$292.00")
    }

    @Test func `ten at 100 including GST shows 90.909 like QuickBooks, and its decimals`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.amountsAre = .inclusive
        editor.lines = try [line("Plugin", 10, 100, rate: gst(in: store))]

        editor.amountsAre = .exclusive

        #expect(editor.caption(for: editor.lines[0], locale: australia) == "10 × $90.909 · GST 10%")
        #expect(editor.amountText(for: editor.lines[0], locale: australia) == "$909.09")
        #expect(editor.summary(locale: australia)?.taxRows.map(\.amount) == ["$90.91"])
        #expect(editor.summary(locale: australia)?.total == "$1,000.00")
    }

    @Test func `the subtotal follows the switch, as the items' amounts do`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.amountsAre = .inclusive
        editor.lines = try [line("Website", 10, 100, rate: gst(in: store))]
        let expected: [(AmountsAre, String, String)] = [
            (.inclusive, "$1,000.00", "$1,000.00"),
            (.exclusive, "$909.09", "$1,000.00"),
            (.noTax, "$909.09", "$909.09"),
            (.inclusive, "$1,000.00", "$1,000.00"),
        ]
        for (mode, subtotal, total) in expected {
            editor.amountsAre = mode
            let summary = try #require(editor.summary(locale: australia))
            #expect(summary.subtotal == subtotal)
            #expect(summary.subtotal == editor.amountText(for: editor.lines[0], locale: australia))
            #expect(summary.total == total)
            #expect(summary.taxRows.map(\.amount) == (mode == .noTax ? [] : ["$90.91"]))
        }
    }

    @Test(arguments: [AmountsAre.exclusive, .inclusive, .noTax])
    func `switching through the modes in any order restores the typed price exactly`(typedIn: AmountsAre) throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.amountsAre = typedIn
        let price = try #require(Decimal(string: "33.33"))
        editor.lines = try [line("Work", 7, price, rate: gst(in: store))]
        let typed = editor.lines
        let modes = [AmountsAre.exclusive, .inclusive, .noTax]

        for first in modes {
            for second in modes {
                for third in modes {
                    for mode in [first, second, third, typedIn] {
                        editor.amountsAre = mode
                    }
                    #expect(editor.lines == typed)
                    #expect(editor.lines[0].typedPrice == nil)
                }
            }
        }
    }

    @Test func `a quantity edited after a switch recalculates from the typed price`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.amountsAre = .inclusive
        editor.lines = try [line("Plugin", 1, 100, rate: gst(in: store))]
        editor.amountsAre = .exclusive
        let sheet = try itemSheet(editor.lines[0], in: editor)
        #expect(sheet.unitPrice == "90.91")

        sheet.quantity = "10"
        sheet.description = "Plugin, 10 sites"

        #expect(sheet.unitPrice == "90.909")
        #expect(sheet.amounts?.total == "$1,000.00")
        try editor.upsert(#require(sheet.makeLine()))
        #expect(editor.summary(locale: australia)?.total == "$1,000.00")
        editor.amountsAre = .inclusive
        #expect(editor.lines[0].unitPrice == 100)
    }

    @Test func `a price or tax edited after a switch is the new typed one`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let rate = try gst(in: store)
        let double = try gst(in: store, 20)
        editor.amountsAre = .inclusive
        editor.lines = [line("A", 1, 100, rate: rate), line("B", 1, 110, rate: rate)]
        editor.amountsAre = .exclusive

        let price = try itemSheet(editor.lines[0], in: editor)
        price.unitPrice = "50"
        price.quantity = "2"
        #expect(price.unitPrice == "50")
        try editor.upsert(#require(price.makeLine()))
        let tax = try itemSheet(editor.lines[1], in: editor)
        tax.taxRate = double
        try editor.upsert(#require(tax.makeLine()))

        editor.amountsAre = .inclusive
        #expect(editor.lines.map(\.unitPrice) == [55, 120])
        editor.amountsAre = .exclusive
        #expect(editor.lines.map(\.unitPrice) == [50, 100])
    }

    @Test func `a rate deleted after a switch keeps the shown price with no tax`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let rate = try gst(in: store)
        editor.amountsAre = .inclusive
        editor.lines = [line("Plugin", 1, 110, rate: rate)]
        editor.amountsAre = .exclusive

        #expect(try rate.remove(from: store.mainContext) == .deleted)
        editor.amountsAre = .inclusive

        #expect(editor.lines[0].taxRate == nil)
        #expect(editor.lines[0].unitPrice == 100)
        #expect(editor.summary(locale: australia)?.total == "$100.00")
    }

    /// Switch, then Add Item at once: the switch can land after the sheet has opened.
    @Test func `a switch that lands while the item sheet is open keeps the total the sheet showed`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let sheet = try itemSheet(line("Kitchen island", 1, 6100, rate: gst(in: store)), in: editor)
        #expect(sheet.amounts?.total == "$6,710.00")

        editor.amountsAre = .inclusive
        try editor.upsert(#require(sheet.makeLine()), pricedAs: sheet.amountsAre)

        #expect(editor.lines[0].unitPrice == 6710)
        #expect(editor.summary(locale: australia)?.total == "$6,710.00")
        editor.amountsAre = .exclusive
        #expect(editor.lines[0].unitPrice == 6100)
    }

    @Test func `a duplicate starts with the original's prices and mode, then converts`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        first.client = client(in: store)
        first.amountsAre = .inclusive
        first.lines = try [line("Plugin", 1, 44, rate: gst(in: store))]
        let original = try first.save()

        let copy = try InvoiceEditorModel(
            context: store.mainContext,
            settings: #require(try BusinessProfile.current(in: store.mainContext)),
            duplicating: original,
            today: day(2026, 12, 8),
            calendar: sydney,
        )
        #expect(copy.amountsAre == .inclusive)
        #expect(copy.lines[0].unitPrice == 44)
        copy.amountsAre = .exclusive
        #expect(copy.lines[0].unitPrice == 40)
        #expect(original.sortedItems[0].unitPrice == 44)
    }

    @Test func `a sent invoice switched away and back isn't edited, and a real switch saves the converted price`(
    ) throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        first.client = client(in: store)
        first.amountsAre = .inclusive
        first.lines = try [line("Plugin", 10, 100, rate: gst(in: store))]
        let invoice = try first.save(now: day(2026, 12, 7))
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)
        let edit = InvoiceEditorModel(context: store.mainContext, settings: profile, invoice: invoice, calendar: sydney)

        for mode in [AmountsAre.noTax, .exclusive, .inclusive] {
            edit.amountsAre = mode
        }
        try edit.save(now: day(2026, 12, 9))
        #expect(invoice.updatedAt == day(2026, 12, 7))

        edit.amountsAre = .exclusive
        try edit.save(now: day(2026, 12, 9))
        #expect(invoice.updatedAt == day(2026, 12, 9))
        #expect(invoice.sortedItems[0].unitPrice == Decimal(string: "90.909"))
        #expect(invoice.sortedItems[0].frozenTaxParts?.lineLabel == "GST 10%")
        #expect(try invoice.totals().total.amount == 1000)
    }

    @Test func `tax taken off and put back around a quantity edit recalculates the price`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let rate = try gst(in: store)
        editor.amountsAre = .inclusive
        editor.lines = [line("Plugin", 1, 100, rate: rate)]
        editor.amountsAre = .exclusive
        let sheet = try itemSheet(editor.lines[0], in: editor)

        sheet.taxRate = nil
        sheet.quantity = "10"
        sheet.taxRate = rate

        #expect(sheet.unitPrice == "90.909")
        try editor.upsert(#require(sheet.makeLine()))
        #expect(editor.summary(locale: australia)?.total == "$1,000.00")
    }

    @Test func `a price typed again after an edit is the typed one, even if it matches the converted one`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.amountsAre = .inclusive
        editor.lines = try [line("Plugin", 1, 100, rate: gst(in: store))]
        editor.amountsAre = .exclusive
        let sheet = try itemSheet(editor.lines[0], in: editor)

        sheet.unitPrice = "50"
        sheet.quantity = "10"
        sheet.unitPrice = "90.91"

        try editor.upsert(#require(sheet.makeLine()))
        #expect(editor.lines[0].typedPrice == nil)
        #expect(editor.summary(locale: australia)?.total == "$1,000.01")
        editor.amountsAre = .inclusive
        #expect(editor.summary(locale: australia)?.total == "$1,000.01")
    }

    @Test func `a rate's percent edited after a switch makes the shown price the typed one`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let rate = try gst(in: store)
        editor.amountsAre = .inclusive
        editor.lines = [line("Plugin", 1, 110, rate: rate)]
        editor.amountsAre = .exclusive
        rate.percent = 20

        let sheet = try itemSheet(editor.lines[0], in: editor)
        sheet.quantity = "2"
        #expect(sheet.unitPrice == "100")

        editor.amountsAre = .inclusive
        #expect(editor.lines[0].unitPrice == 120)
        #expect(editor.summary(locale: australia)?.total == "$120.00")
    }

    @Test func `a rate only renamed after a switch still restores the typed price`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let rate = try gst(in: store)
        let price = try #require(Decimal(string: "33.33"))
        editor.amountsAre = .inclusive
        editor.lines = [line("Plugin", 7, price, rate: rate)]
        editor.amountsAre = .exclusive
        rate.name = "Goods tax"
        editor.amountsAre = .inclusive
        #expect(editor.lines[0].unitPrice == price)
    }

    @Test func `lines moved, removed or renamed between switches keep their own typed prices`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let rate = try gst(in: store)
        editor.amountsAre = .inclusive
        editor.lines = [line("A", 1, 100, rate: rate), line("B", 1, 60, rate: rate), line("C", 1, 27, rate: rate)]
        editor.amountsAre = .exclusive

        editor.moveLines(fromOffsets: [0], toOffset: 3)
        editor.deleteLine(id: editor.lines[1].id)
        let sheet = try itemSheet(editor.lines[0], in: editor)
        sheet.description = "B, renamed"
        try editor.upsert(#require(sheet.makeLine()))
        editor.lines.append(line("D", 1, 40, rate: rate))
        editor.amountsAre = .inclusive

        #expect(editor.lines.map(\.description) == ["B, renamed", "A", "D"])
        #expect(editor.lines.map(\.unitPrice) == [60, 100, 44])
    }

    @Test func `a converted price reads back exactly with a decimal comma`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.amountsAre = .inclusive
        editor.lines = try [line("Work", 1000, 1234, rate: gst(in: store))]
        editor.amountsAre = .exclusive
        let sheet = try ItemEditModel(
            line: editor.lines[0],
            rates: editor.taxRates,
            defaultRate: nil,
            amountsAre: .exclusive,
            currency: #require(editor.currency),
            locale: Locale(identifier: "de_DE"),
        )
        #expect(sheet.unitPrice == "1121,8182")
        #expect(sheet.makeLine() == editor.lines[0])
        #expect(sheet.makeLine()?.typedPrice == editor.lines[0].typedPrice)
    }

    /// Someone who registers for tax later: their old items were never marked as no tax.
    @Test func `a saved item from an invoice without tax starts on the default rate`() throws {
        let store = try emptyStore()
        let old = newEditor(in: store)
        old.client = client(in: store)
        old.amountsAre = .noTax
        old.lines = [line("Consulting", 1, 100)]
        old.lines[0].saysTax = false
        try old.save()
        let mixed = newEditor(in: store)
        mixed.client = old.client
        mixed.lines = [line("Permit", 1, 120)]
        try mixed.save()
        let rate = try gst(in: store)
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        profile.defaultTaxRate = rate

        let items = SavedItem.all(in: store.mainContext)
        let consulting = try #require(items.first { $0.itemDescription == "Consulting" })
        #expect(consulting.rate(default: rate) === rate)
        let permit = try #require(items.first { $0.itemDescription == "Permit" })
        #expect(
            permit.rate(default: rate) == nil,
            "picked as No tax on an invoice that charges tax",
        )
    }

    @Test func `changing the tax settings leaves the open invoice's Amounts are alone`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.lines = try [line("Design", 1, 40, rate: gst(in: store))]
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        let tax = TaxSettingsModel(settings: profile, context: store.mainContext)

        try tax.setAmountsAre(.inclusive)
        try tax.setNotRegistered(true)

        #expect(editor.amountsAre == .exclusive)
        #expect(editor.lines[0].unitPrice == 40)
        #expect(editor.summary(locale: australia)?.total == "$44.00")
    }
}
