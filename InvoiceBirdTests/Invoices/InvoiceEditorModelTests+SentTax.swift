import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Editing a sent invoice: each item keeps the tax it was sent with until another is picked.
extension InvoiceEditorModelTests {
    /// A sent invoice with one $100 item, opened in the editor after `change` was made to its rate.
    private struct Sent {
        let store: ModelContainer
        let invoice: Invoice
        let rate: TaxRate
        let editor: InvoiceEditorModel

        var item: LineItem {
            invoice.sortedItems[0]
        }

        @MainActor var total: Decimal? {
            try? invoice.totals().total.amount
        }
    }

    private func sent(
        in mode: AmountsAre = .exclusive,
        price: Decimal = 100,
        second: TaxComponent? = nil,
        taxed: Bool = true,
        change: (TaxRate) -> Void = { $0.percent = 15 },
    ) throws -> Sent {
        let store = try emptyStore()
        let first = newEditor(in: store)
        let gst = TaxRate(name: "GST", percent: 10)
        gst.secondPart = second
        store.mainContext.insert(gst)
        first.client = client(in: store)
        first.amountsAre = mode
        first.lines = [line("Logo", 1, price, rate: taxed ? gst : nil)]
        let invoice = try first.save(now: day(2026, 12, 7))
        try invoice.markSent(at: day(2026, 12, 7), settings: first.settings)
        change(gst)
        try store.mainContext.save()
        return Sent(store: store, invoice: invoice, rate: gst, editor: edit(invoice, first.settings, store))
    }

    private func edit(_ invoice: Invoice, _ settings: BusinessProfile, _ store: ModelContainer) -> InvoiceEditorModel {
        InvoiceEditorModel(context: store.mainContext, settings: settings, invoice: invoice, calendar: sydney)
    }

    private func sheet(_ line: InvoiceEditorModel.Line?, in editor: InvoiceEditorModel) throws -> ItemEditModel {
        try ItemEditModel(
            line: line,
            rates: editor.taxRates,
            defaultRate: editor.defaultTaxRate,
            amountsAre: editor.amountsAre,
            currency: #require(editor.currency),
            locale: english,
        )
    }

    private var english: Locale {
        Locale(identifier: "en_AU")
    }

    @Test func `a sent invoice opens and saves with the tax it was sent with, twice`() throws {
        let sent = try sent()
        #expect(sent.editor.summary(locale: english)?.total == "$110.00")
        #expect(sent.editor.caption(for: sent.editor.lines[0], locale: english) == "1 × $100.00 · GST 10%")

        for notes in ["Thanks", "Thanks again"] {
            let editor = edit(sent.invoice, sent.editor.settings, sent.store)
            editor.notes = notes
            try editor.save(now: day(2026, 12, 9))
            #expect(sent.total == 110)
            #expect(sent.item.frozenTaxParts?.lineLabel == "GST 10%")
            #expect(sent.item.taxRate === sent.rate)
        }
    }

    @Test func `both parts, and a renamed rate's old name, stay on a sent invoice`() throws {
        let qst = try TaxComponent(name: "QST", percent: #require(Decimal(string: "9.975")))
        let quebec = try sent(second: qst) { $0.secondPart = nil }
        quebec.editor.notes = "Merci"
        try quebec.editor.save()
        #expect(quebec.item.frozenTaxParts?.components.map(\.name) == ["GST", "QST"])

        let renamed = try sent { $0.name = "VAT" }
        renamed.editor.notes = "Thanks"
        try renamed.editor.save()
        #expect(renamed.item.frozenTaxParts?.lineLabel == "GST 10%")
    }

    @Test func `new details on a sent item keep its tax`() throws {
        let sent = try sent()
        let sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.quantity = "2"
        sheet.unitPrice = "50.5"
        #expect(sheet.amounts?.taxLabel == "GST 10%")
        #expect(sheet.amounts?.total == "$111.10")
        try sent.editor.upsert(#require(sheet.makeLine()))
        try sent.editor.save()
        #expect(sent.total == Decimal(string: "111.1"))
    }

    @Test func `switching Amounts are converts with the sent tax, and back again changes nothing`() throws {
        let sent = try sent()
        sent.editor.amountsAre = .inclusive
        #expect(sent.editor.lines[0].unitPrice == 110)
        let sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.quantity = "2"
        #expect(sheet.unitPrice == "110")
        sent.editor.amountsAre = .noTax
        #expect(sent.editor.lines[0].unitPrice == 100)
        sent.editor.amountsAre = .exclusive
        try sent.editor.save(now: day(2026, 12, 9))
        #expect(sent.invoice.updatedAt == day(2026, 12, 7), "untouched")

        sent.editor.amountsAre = .inclusive
        try sent.editor.save(now: day(2026, 12, 9))
        #expect(sent.item.unitPrice == 110)
        #expect(sent.total == 110)
    }

    @Test func `an invoice sent as No tax gets the sent rate when switched`() throws {
        let sent = try sent(in: .noTax)
        #expect(sent.editor.summary(locale: english)?.total == "$100.00")
        sent.editor.amountsAre = .exclusive
        #expect(sent.editor.summary(locale: english)?.total == "$110.00")
    }

    @Test func `the sent tax is listed only when its rate has changed`() throws {
        let changed = try sent()
        let sheet = try sheet(changed.editor.lines[0], in: changed.editor)
        #expect(sheet.sentTaxLabel == "GST 10% (as sent)")
        #expect(sheet.isSentTaxPicked)
        #expect(!sheet.isPicked(changed.rate))
        #expect(!sheet.isPicked(nil))
        #expect(sheet.rates.map(sheet.label(for:)) == ["GST 15%"])

        let same = try sent { _ in }
        let plain = try self.sheet(same.editor.lines[0], in: same.editor)
        #expect(plain.sentTaxLabel == nil)
        #expect(plain.isPicked(same.rate))

        let untaxed = try sent(taxed: false)
        let none = try self.sheet(untaxed.editor.lines[0], in: untaxed.editor)
        #expect(none.sentTaxLabel == nil)
        #expect(none.isPicked(nil))
        #expect(none.amounts?.total == "$100.00")
    }

    @Test func `another tax can be picked, and the sent one again, until it's saved`() throws {
        let sent = try sent()
        var sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.taxRate = sent.rate
        #expect(sheet.isPicked(sent.rate))
        #expect(!sheet.isSentTaxPicked)
        #expect(sheet.amounts?.total == "$115.00")
        try sent.editor.upsert(#require(sheet.makeLine()))
        #expect(sent.editor.summary(locale: english)?.total == "$115.00")

        sheet = try self.sheet(sent.editor.lines[0], in: sent.editor)
        #expect(sheet.isPicked(sent.rate))
        #expect(sheet.sentTaxLabel == "GST 10% (as sent)")
        sheet.pickSentTax()
        #expect(sheet.amounts?.total == "$110.00")
        try sent.editor.upsert(#require(sheet.makeLine()))
        try sent.editor.save(now: day(2026, 12, 9))
        #expect(sent.invoice.updatedAt == day(2026, 12, 7), "back as it was sent, so untouched")

        sheet.taxRate = sent.rate
        try sent.editor.upsert(#require(sheet.makeLine()))
        try sent.editor.save(now: day(2026, 12, 9))
        #expect(sent.invoice.updatedAt == day(2026, 12, 9), "the same rate at its new % is a change")
        #expect(sent.item.frozenTaxParts?.lineLabel == "GST 15%")
        let again = edit(sent.invoice, sent.editor.settings, sent.store)
        #expect(try self.sheet(again.lines[0], in: again).sentTaxLabel == nil)
    }

    @Test func `picking No tax on a sent item removes its tax`() throws {
        let sent = try sent()
        let sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.taxRate = nil
        #expect(sheet.isPicked(nil))
        try sent.editor.upsert(#require(sheet.makeLine()))
        try sent.editor.save()
        #expect(sent.total == 100)
        #expect(sent.item.frozenTaxParts == nil)
    }

    @Test func `an item added to a sent invoice takes the rate now, on its own tax row`() throws {
        let sent = try sent()
        sent.editor.lines.append(line("Extra", 1, 100, rate: sent.rate))
        #expect(sent.editor.summary(locale: english)?.taxRows.map(\.label) == ["GST 10%", "GST 15%"])
        try sent.editor.save()
        #expect(sent.invoice.sortedItems.map(\.frozenTaxParts?.lineLabel) == ["GST 10%", "GST 15%"])
        #expect(sent.total == 225)
    }

    @Test func `a rate changed from the item sheet leaves the sent item alone`() throws {
        let sent = try sent { _ in }
        let sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sent.rate.percent = 15
        sheet.refresh(rates: sent.editor.taxRates)
        #expect(sheet.sentTaxLabel == "GST 10% (as sent)")
        #expect(sheet.isSentTaxPicked)
        #expect(sheet.amounts?.total == "$110.00")
        #expect(sent.editor.summary(locale: english)?.total == "$110.00")
    }

    @Test func `an archived rate keeps its label, or its sent tax once it changed`() throws {
        let archived = try sent { $0.isArchived = true }
        let same = try sheet(archived.editor.lines[0], in: archived.editor)
        #expect(same.rates.map(same.label(for:)) == ["GST 10% (archived)"])
        #expect(same.isPicked(archived.rate))
        #expect(same.sentTaxLabel == nil)

        let changed = try sent {
            $0.percent = 15
            $0.isArchived = true
        }
        let sheet = try sheet(changed.editor.lines[0], in: changed.editor)
        #expect(sheet.sentTaxLabel == "GST 10% (as sent)")
        #expect(sheet.rates.isEmpty)
    }

    @Test func `the sent rate picked back after another keeps the sent tax`() throws {
        let sent = try sent { _ in }
        let other = TaxRate(name: "PST", percent: 7)
        sent.store.mainContext.insert(other)
        let sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.taxRate = other
        #expect(sheet.amounts?.total == "$107.00")
        sheet.taxRate = sent.rate
        sent.rate.percent = 15
        #expect(sheet.amounts?.total == "$110.00")
    }

    @Test func `a duplicate, and an invoice marked not sent, follow the rate now`() throws {
        let sent = try sent()
        let copy = InvoiceEditorModel(
            context: sent.store.mainContext,
            settings: sent.editor.settings,
            duplicating: sent.invoice,
            today: day(2026, 12, 8),
            calendar: sydney,
        )
        #expect(copy.summary(locale: english)?.total == "$115.00")
        #expect(try sheet(copy.lines[0], in: copy).sentTaxLabel == nil)

        try sent.invoice.markNotSent()
        let draft = edit(sent.invoice, sent.editor.settings, sent.store)
        #expect(draft.summary(locale: english)?.total == "$115.00")
        #expect(try sheet(draft.lines[0], in: draft).sentTaxLabel == nil)
    }

    @Test func `an item sent without tax stays without it, even with a rate linked`() throws {
        let sent = try sent()
        sent.item.frozenTaxParts = nil
        let editor = edit(sent.invoice, sent.editor.settings, sent.store)
        #expect(editor.summary(locale: english)?.total == "$100.00")
        #expect(try sheet(editor.lines[0], in: editor).isPicked(nil))
        editor.notes = "Thanks"
        try editor.save()
        #expect(sent.total == 100)
    }

    @Test func `a typed price comes back when the sent tax does`() throws {
        let sent = try sent(in: .inclusive)
        sent.editor.amountsAre = .exclusive
        #expect(sent.editor.lines[0].unitPrice == Decimal(string: "90.91"))
        let sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.taxRate = sent.rate
        #expect(sheet.unitPrice == "90.91")
        sheet.quantity = "10"
        #expect(sheet.unitPrice == "90.91")
        sheet.pickSentTax()
        #expect(sheet.unitPrice == "90.909")
        sheet.quantity = "1"
        try sent.editor.upsert(#require(sheet.makeLine()))
        sent.editor.amountsAre = .inclusive
        #expect(sent.editor.lines[0].unitPrice == 100)
    }

    @Test func `sent again after Mark as Not Sent, the item keeps the tax of the second sending`() throws {
        let sent = try sent()
        try sent.invoice.markNotSent()
        try sent.invoice.markSent(at: day(2026, 12, 8), settings: sent.editor.settings)
        sent.rate.percent = 20
        let editor = edit(sent.invoice, sent.editor.settings, sent.store)
        editor.notes = "Thanks"
        try editor.save()
        #expect(sent.item.frozenTaxParts?.lineLabel == "GST 15%")
        #expect(sent.total == 115)
    }

    @Test func `picking the sent tax leaves a price remembered under today's rate alone`() throws {
        let sent = try sent(in: .inclusive)
        var sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.taxRate = sent.rate
        try sent.editor.upsert(#require(sheet.makeLine()))
        sent.editor.amountsAre = .exclusive
        sheet = try self.sheet(sent.editor.lines[0], in: sent.editor)
        #expect(sheet.unitPrice == "86.96")
        sheet.taxRate = nil
        sheet.quantity = "10"
        sheet.pickSentTax()
        #expect(sheet.unitPrice == "86.96")
    }

    @Test func `today's rate stays listed once picked, even when it's archived after`() throws {
        let sent = try sent()
        let sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.taxRate = sent.rate
        sent.rate.isArchived = true
        sheet.refresh(rates: sent.editor.taxRates)
        #expect(sheet.rates.map(sheet.label(for:)) == ["GST 15% (archived)"])
        #expect(sheet.isPicked(sent.rate))
    }

    @Test func `the sent tax's own rate stays listed after another is picked and it's archived`() throws {
        let sent = try sent { $0.isArchived = true }
        let other = TaxRate(name: "PST", percent: 7)
        sent.store.mainContext.insert(other)
        var sheet = try sheet(sent.editor.lines[0], in: sent.editor)
        sheet.taxRate = other
        try sent.editor.upsert(#require(sheet.makeLine()))
        sheet = try self.sheet(sent.editor.lines[0], in: sent.editor)
        #expect(sheet.rates.map(sheet.label(for:)) == ["PST 7%", "GST 10% (archived)"])
        sheet.taxRate = sent.rate
        try sent.editor.upsert(#require(sheet.makeLine()))
        try sent.editor.save(now: day(2026, 12, 9))
        #expect(sent.invoice.updatedAt == day(2026, 12, 7), "back as it was sent, so untouched")
    }
}
