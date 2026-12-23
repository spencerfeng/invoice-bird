import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// An item's name goes everywhere its description does (2026-12-23).
extension InvoiceEditorModelTests {
    private func named(_ name: String, _ description: String = "", price: Decimal = 100) -> InvoiceEditorModel.Line {
        InvoiceEditorModel.Line(name: name, description: description, quantity: 1, unitPrice: price, taxRate: nil)
    }

    private func saved(_ lines: [InvoiceEditorModel.Line], in store: ModelContainer) throws -> Invoice {
        let editor = newEditor(in: store)
        editor.client = client(in: store)
        editor.lines = lines
        return try editor.save(now: day(2026, 12, 7))
    }

    private func edit(_ invoice: Invoice, in store: ModelContainer) throws -> InvoiceEditorModel {
        try InvoiceEditorModel(
            context: store.mainContext,
            settings: #require(try BusinessProfile.current(in: store.mainContext)),
            invoice: invoice,
            calendar: sydney,
        )
    }

    private func sheet(_ line: InvoiceEditorModel.Line? = nil) throws -> ItemEditModel {
        try ItemEditModel(
            line: line,
            rates: [],
            defaultRate: nil,
            amountsAre: .exclusive,
            currency: #require(Currency(code: "AUD")),
            locale: Locale(identifier: "en_AU"),
        )
    }

    @Test func `the item sheet needs a name or a description, and trims both`() throws {
        let sheet = try sheet()
        sheet.unitPrice = "95"
        #expect(sheet.makeLine() == nil)
        sheet.name = " Revisions "
        #expect(sheet.makeLine()?.name == "Revisions")
        #expect(sheet.makeLine()?.description.isEmpty == true)
        sheet.description = "Third round\n"
        #expect(sheet.makeLine()?.description == "Third round")
        sheet.name = "  "
        #expect(sheet.makeLine()?.name.isEmpty == true)
        sheet.description = " "
        #expect(sheet.makeLine() == nil)
    }

    @Test func `an old item opens with an empty name and saves without one`() throws {
        let line = line("Website design, per page")
        let sheet = try sheet(line)
        #expect(sheet.name.isEmpty)
        #expect(sheet.description == "Website design, per page")
        #expect(sheet.makeLine() == line)
    }

    @Test func `the name is saved, and shown when the invoice is edited or duplicated`() throws {
        let store = try emptyStore()
        let invoice = try saved([named("Logo design", "Two concepts"), line("Hosting")], in: store)
        #expect(invoice.sortedItems.map(\.name) == ["Logo design", ""])

        let editor = try edit(invoice, in: store)
        #expect(editor.lines.map(\.name) == ["Logo design", ""])
        #expect(try sheet(editor.lines[0]).name == "Logo design")
        editor.lines.swapAt(0, 1)
        try editor.save()
        #expect(invoice.sortedItems.map(\.name) == ["", "Logo design"])
        #expect(invoice.sortedItems.map(\.itemDescription) == ["Hosting", "Two concepts"])

        let copy = InvoiceEditorModel(
            context: store.mainContext,
            settings: editor.settings,
            duplicating: invoice,
            today: day(2026, 12, 30),
            calendar: sydney,
        )
        #expect(try copy.save().sortedItems.map(\.name) == ["", "Logo design"])
    }

    @Test func `renaming an item on a sent invoice counts as an edit and leaves its tax alone`() throws {
        let store = try emptyStore()
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        let invoice = try saved([line("Two concepts", rate: gst)], in: store)
        let settings = try #require(try BusinessProfile.current(in: store.mainContext))
        try invoice.markSent(at: day(2026, 12, 7), settings: settings)
        gst.percent = 15

        let editor = try edit(invoice, in: store)
        let sheet = try sheet(editor.lines[0])
        sheet.name = "Logo design"
        try editor.upsert(#require(sheet.makeLine()))
        try editor.save(now: day(2026, 12, 9))

        #expect(invoice.updatedAt == day(2026, 12, 9))
        #expect(invoice.sentAt == day(2026, 12, 7))
        #expect(invoice.sortedItems[0].name == "Logo design")
        #expect(invoice.sortedItems[0].itemDescription == "Two concepts")
        #expect(invoice.sortedItems[0].frozenTaxParts?.lineLabel == "GST 10%")
    }

    @Test func `there is one chip per name, filled from the latest item; an old item goes by its description`() throws {
        let store = try emptyStore()
        let first = try saved([named("Logo design", "Two concepts"), line("Hosting", 3, 20)], in: store)
        let second = try InvoiceEditorModel(
            context: store.mainContext,
            settings: #require(try BusinessProfile.current(in: store.mainContext)),
            today: day(2026, 12, 8),
            calendar: sydney,
        )
        second.client = first.client
        second.lines = [named(" logo design", "Five concepts", price: 250)]
        try second.save(now: day(2026, 12, 8))

        let editor = InvoiceEditorModel(
            context: store.mainContext, settings: second.settings, today: day(2026, 12, 9), calendar: sydney,
        )
        let recent = editor.recentItems()
        #expect(recent.map(\.title) == ["logo design", "Hosting"])

        let sheet = try sheet()
        sheet.quantity = "4"
        sheet.use(recent[0])
        #expect(sheet.name == " logo design")
        #expect(sheet.description == "Five concepts")
        #expect(sheet.unitPrice == "250")
        #expect(sheet.quantity == "1")

        sheet.use(recent[1])
        #expect(sheet.name.isEmpty, "the last chip's name doesn't stay")
        #expect(sheet.description == "Hosting")
        #expect(sheet.unitPrice == "20")
    }
}
