import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct InvoiceEditorModelTests {
    func settings(in store: ModelContainer) -> BusinessProfile {
        let profile = BusinessProfile(name: "Feng Design")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        profile.numberPrefix = "INV-"
        profile.nextInvoiceNumber = "0042"
        profile.defaultTermsDays = 14
        store.mainContext.insert(profile)
        return profile
    }

    func newEditor(in store: ModelContainer) -> InvoiceEditorModel {
        InvoiceEditorModel(
            context: store.mainContext,
            settings: settings(in: store),
            today: day(2026, 12, 7),
            calendar: sydney,
        )
    }

    @Test func `a new invoice starts from Settings but takes nothing until it's saved`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)

        #expect(editor.isNew)
        #expect(editor.number == "INV-0042")
        #expect(sydney.isDate(editor.issueDate, inSameDayAs: day(2026, 12, 7)))
        #expect(sydney.isDate(editor.dueDate, inSameDayAs: day(2026, 12, 21)))
        #expect(editor.termsDays == 14)
        #expect(editor.amountsAre == .exclusive)
        #expect(try store.mainContext.fetch(FetchDescriptor<Invoice>()).isEmpty)
        #expect(try BusinessProfile.current(in: store.mainContext)?.nextInvoiceNumber == "0042")
    }

    func client(_ name: String = "Northwind Studio", in store: ModelContainer) -> Client {
        let client = Client(name: name)
        store.mainContext.insert(client)
        return client
    }

    func line(
        _ description: String = "Brand identity design",
        _ quantity: Decimal = 1,
        _ price: Decimal = 1800,
        rate: TaxRate? = nil,
    ) -> InvoiceEditorModel.Line {
        InvoiceEditorModel.Line(description: description, quantity: quantity, unitPrice: price, taxRate: rate)
    }

    @Test func `saving needs a client, an item and a number`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        #expect(editor.missing == "Choose who to bill.")

        editor.client = client(in: store)
        #expect(editor.missing == "Add an item.")

        editor.lines = [line()]
        editor.number = "  "
        #expect(editor.missing == "Enter an invoice number.")

        editor.number = "INV-0042"
        #expect(editor.missing == nil)
    }

    @Test func `saving creates the draft with what was entered and only then takes its number`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        editor.client = client(in: store)
        editor.lines = [line(rate: gst), line("Website design, per page", 4, 150)]
        editor.notes = "Thanks for your business."

        let invoice = try editor.save()

        #expect(invoice.number == "INV-0042")
        #expect(invoice.client?.name == "Northwind Studio")
        #expect(invoice.currencyCode == "AUD")
        #expect(invoice.notes == "Thanks for your business.")
        #expect(invoice.sentAt == nil)
        #expect(invoice.sortedItems.map(\.itemDescription) == ["Brand identity design", "Website design, per page"])
        #expect(invoice.sortedItems.first?.taxRate?.name == "GST")
        #expect(try invoice.totals().total.amount == 2580)
        #expect(try BusinessProfile.current(in: store.mainContext)?.nextInvoiceNumber == "0043")
        #expect(try store.mainContext.fetch(FetchDescriptor<Invoice>()).count == 1)
    }

    @Test func `a saved draft survives relaunch, lines and all`() throws {
        let store = try diskStore()
        let editor = newEditor(in: store)
        editor.client = client(in: store)
        editor.lines = [line(), line("Website design, per page", 4, 150)]
        try editor.save()

        let url = try #require(store.configurations.first?.url)
        let relaunched = try ModelContainer(
            for: AppModelContainer.schema,
            migrationPlan: InvoiceBirdMigrationPlan.self,
            configurations: ModelConfiguration(schema: AppModelContainer.schema, url: url, cloudKitDatabase: .none),
        )
        let saved = try #require(try relaunched.mainContext.fetch(FetchDescriptor<Invoice>()).first)
        #expect(saved.number == "INV-0042")
        #expect(saved.client?.name == "Northwind Studio")
        #expect(saved.sortedItems.map(\.itemDescription) == ["Brand identity design", "Website design, per page"])
        #expect(saved.status(today: day(2026, 12, 7), calendar: sydney) == .draft)
    }

    @Test func `editing a draft shows it and saves over it, and leaving without saving changes nothing`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        first.client = client(in: store)
        first.lines = [line(), line("Website design, per page", 4, 150)]
        let invoice = try first.save()
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))

        let abandoned = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            invoice: invoice,
            calendar: sydney,
        )
        abandoned.lines.removeAll()
        abandoned.notes = "Never saved"
        #expect(invoice.sortedItems.count == 2)
        #expect(invoice.notes.isEmpty)

        let editor = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            invoice: invoice,
            calendar: sydney,
        )
        #expect(editor.isNew == false)
        #expect(editor.number == "INV-0042")
        #expect(editor.client?.name == "Northwind Studio")
        #expect(editor.lines.map(\.description) == ["Brand identity design", "Website design, per page"])

        editor.lines.remove(at: 0)
        editor.number = "INV-0050"
        try editor.save()

        #expect(try store.mainContext.fetch(FetchDescriptor<Invoice>()).count == 1)
        #expect(invoice.number == "INV-0050")
        #expect(invoice.sortedItems.map(\.itemDescription) == ["Website design, per page"])
        #expect(try store.mainContext.fetch(FetchDescriptor<LineItem>()).count == 1)
        #expect(profile.nextInvoiceNumber == "0051")
    }

    @Test func `moving the issue date keeps the terms, and the due date can be set by hand`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)

        editor.issueDate = day(2026, 12, 10)
        #expect(sydney.isDate(editor.dueDate, inSameDayAs: day(2026, 12, 24)))
        #expect(editor.termsDays == 14)

        editor.dueDate = day(2027, 1, 9)
        #expect(editor.termsDays == 30)
    }

    @Test func `a number another invoice has shows a warning but doesn't stop saving`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        first.client = client(in: store)
        first.lines = [line()]
        let saved = try first.save()

        let second = newEditor(in: store)
        second.client = saved.client
        second.lines = [line()]
        #expect(second.number == "INV-0043")
        #expect(second.isDuplicateNumber == false)
        second.number = "inv-0042"
        #expect(second.isDuplicateNumber)
        #expect(second.missing == nil)

        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        let reopened = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            invoice: saved,
            calendar: sydney,
        )
        #expect(reopened.isDuplicateNumber == false)
    }

    @Test func `a new invoice starts with the latest invoice's notes, and saving stamps the time`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        #expect(first.notes.isEmpty)
        first.client = client(in: store)
        first.lines = [line()]
        first.notes = "Thanks for your business. Payment by bank transfer."
        let saved = try first.save(now: day(2026, 12, 7))
        #expect(saved.createdAt == day(2026, 12, 7))
        #expect(saved.updatedAt == day(2026, 12, 7))

        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        let edit = InvoiceEditorModel(context: store.mainContext, settings: profile, invoice: saved, calendar: sydney)
        edit.lines[0].quantity = 2
        try edit.save(now: day(2026, 12, 9))
        #expect(saved.createdAt == day(2026, 12, 7))
        #expect(saved.updatedAt == day(2026, 12, 9))

        let next = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            today: day(2026, 12, 10),
            calendar: sydney,
        )
        #expect(next.notes == "Thanks for your business. Payment by bank transfer.")
    }

    @Test func `totals group tax by rate, like the board`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let gst = TaxRate(name: "GST", percent: 10)
        let gstFree = TaxRate(name: "GST free", percent: 0)
        [gst, gstFree].forEach(store.mainContext.insert)
        editor.lines = [line(rate: gst), line("Website design, per page", 4, 150, rate: gstFree)]
        let australia = Locale(identifier: "en_AU")

        let summary = try #require(editor.summary(locale: australia))
        #expect(summary.subtotal == "$2,400.00")
        #expect(summary.taxRows.map(\.label) == ["GST 10%", "GST free 0%"])
        #expect(summary.taxRows.map(\.amount) == ["$180.00", "$0.00"])
        #expect(summary.total == "$2,580.00")
        #expect(editor.caption(for: editor.lines[0], locale: australia) == "1 × $1,800.00 · GST 10%")
        #expect(editor.caption(for: editor.lines[1], locale: australia) == "4 × $150.00 · GST free")
        #expect(editor.amountText(for: editor.lines[0], locale: australia) == "$1,800.00")
        #expect(editor.amountText(for: editor.lines[1], locale: australia) == "$600.00")

        editor.amountsAre = .inclusive
        #expect(editor.summary(locale: australia)?.taxRows.first?.label == "Includes GST 10%")
        #expect(editor.summary(locale: australia)?.total == "$2,580.00", "the prices convert, the total stays")

        editor.amountsAre = .noTax
        #expect(editor.summary(locale: australia)?.taxRows.isEmpty == true)
        #expect(editor.caption(for: editor.lines[0], locale: australia) == "1 × $1,800.00")
    }

    @Test func `the template follows Settings unless this invoice picks one, and Premium ones only explain themselves`(
    ) throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        #expect(editor.template == nil)
        #expect(editor.templateLabel == "Default (Classic)")

        editor.pick(.modern)
        #expect(editor.template == nil)
        #expect(editor.premiumTemplateNote == "Modern is a Premium template.")

        editor.pick(.classic)
        #expect(editor.template == .classic)
        #expect(editor.templateLabel == "Classic")
        #expect(editor.premiumTemplateNote == nil)

        editor.client = client(in: store)
        editor.lines = [line()]
        #expect(try editor.save().templateID == "classic")
    }

    @Test func `lines can be added, changed, reordered and deleted`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.upsert(line("A"))
        editor.upsert(line("B"))
        editor.upsert(line("C"))

        var changed = editor.lines[1]
        changed.quantity = 5
        editor.upsert(changed)
        #expect(editor.lines.map(\.description) == ["A", "B", "C"])
        #expect(editor.lines[1].quantity == 5)

        editor.moveLines(fromOffsets: IndexSet(integer: 2), toOffset: 0)
        #expect(editor.lines.map(\.description) == ["C", "A", "B"])

        editor.deleteLines(atOffsets: IndexSet(integer: 1))
        #expect(editor.lines.map(\.description) == ["C", "B"])

        editor.deleteLine(id: editor.lines[0].id)
        #expect(editor.lines.map(\.description) == ["B"])
    }

    @Test func `recent items come from earlier invoices, newest first, one per description`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        first.client = client(in: store)
        first.lines = [line("Revisions", 3, 95), line("Stock photo", 1, 120)]
        try first.save(now: day(2026, 12, 1))
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        let second = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            today: day(2026, 12, 7),
            calendar: sydney,
        )
        second.client = first.client
        second.lines = [line("Website design, per page", 4, 150), line("revisions", 2, 100)]
        try second.save(now: day(2026, 12, 7))

        let editor = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            today: day(2026, 12, 8),
            calendar: sydney,
        )
        let recent = editor.recentItems()

        #expect(recent.map(\.description) == ["Website design, per page", "revisions", "Stock photo"])
        #expect(recent[1].unitPrice == 100)

        let voided = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            today: day(2026, 12, 9),
            calendar: sydney,
        )
        voided.client = first.client
        voided.lines = [line("Cancelled job", 1, 999)]
        let cancelled = try voided.save(now: day(2026, 12, 9))
        cancelled.sentAt = day(2026, 12, 9)
        cancelled.voidedAt = day(2026, 12, 9)
        #expect(editor.recentItems().map(\.description).contains("Cancelled job") == false)
    }
}

/// What the Add item sheet gets from the editor.
extension InvoiceEditorModelTests {
    @Test func `the item sheet offers the rates in use, oldest first, with the default picked`() throws {
        let store = try emptyStore()
        let profile = settings(in: store)
        let gst = TaxRate(name: "GST", percent: 10)
        gst.createdAt = day(2026, 12, 1)
        let free = TaxRate(name: "GST free", percent: 0)
        free.createdAt = day(2026, 12, 2)
        let old = TaxRate(name: "Old GST", percent: 12)
        old.isArchived = true
        [free, gst, old].forEach(store.mainContext.insert)
        profile.defaultTaxRate = gst

        let editor = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            today: day(2026, 12, 7),
            calendar: sydney,
        )

        #expect(editor.taxRates.map(\.name) == ["GST", "GST free"])
        #expect(editor.defaultTaxRate === gst)
    }

    @Test func `the item sheet's tax section is named with the country's tax word`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        #expect(editor.taxWord == "GST")

        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        profile.countryCode = "GB"
        let british = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            today: day(2026, 12, 7),
            calendar: sydney,
        )
        #expect(british.taxWord == "VAT")
    }
}

/// No tax on one line of an invoice that charges tax (Spencer, 2026-12-23).
extension InvoiceEditorModelTests {
    private func mixedLines(in store: ModelContainer) throws -> [InvoiceEditorModel.Line] {
        let gst = TaxRate(name: "GST", percent: 10)
        let free = TaxRate(name: "GST free", percent: 0)
        [gst, free].forEach(store.mainContext.insert)
        try store.mainContext.save()
        return [
            line(rate: gst),
            line("Website design, per page", 4, 150, rate: free),
            line("Council permit fee", 1, 120),
        ]
    }

    @Test func `a No tax line counts in the subtotal, has no tax row and says so in its caption`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.lines = try mixedLines(in: store)
        let australia = Locale(identifier: "en_AU")

        let exclusive = try #require(editor.summary(locale: australia))
        #expect(exclusive.subtotal == "$2,520.00")
        #expect(exclusive.taxRows.map(\.label) == ["GST 10%", "GST free 0%"])
        #expect(exclusive.taxRows.map(\.amount) == ["$180.00", "$0.00"])
        #expect(exclusive.total == "$2,700.00")
        #expect(editor.caption(for: editor.lines[2], locale: australia) == "1 × $120.00 · No tax")

        // The same prices typed as inclusive.
        let lines = editor.lines
        editor.lines = []
        editor.amountsAre = .inclusive
        editor.lines = lines
        let inclusive = try #require(editor.summary(locale: australia))
        #expect(inclusive.subtotal == "$2,520.00")
        #expect(inclusive.taxRows.map(\.amount) == ["$163.64", "$0.00"])
        #expect(inclusive.total == "$2,520.00")

        editor.amountsAre = .noTax
        #expect(editor.caption(for: editor.lines[2], locale: australia) == "1 × $120.00")
    }

    @Test func `sending freezes No tax, whatever the line's rate becomes`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.client = client(in: store)
        editor.lines = try mixedLines(in: store)
        let invoice = try editor.save()
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))

        try invoice.markSent(at: day(2026, 12, 7), settings: profile)

        let permit = invoice.sortedItems[2]
        #expect(permit.frozenTaxParts == nil)
        permit.taxRate = invoice.sortedItems[0].taxRate
        #expect(permit.taxParts == nil)
        #expect(try invoice.totals().total.amount == 2700)
    }

    @Test func `an unsaved line whose rate is deleted falls back to No tax and still saves`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.client = client(in: store)
        editor.lines = try mixedLines(in: store)
        let gst = try #require(editor.lines[0].taxRate)
        let australia = Locale(identifier: "en_AU")

        #expect(try gst.remove(from: store.mainContext) == .deleted)

        #expect(editor.lines[0].taxRate == nil)
        #expect(editor.caption(for: editor.lines[0], locale: australia) == "1 × $1,800.00 · No tax")
        #expect(editor.summary(locale: australia)?.total == "$2,520.00")
        let invoice = try editor.save()
        #expect(invoice.sortedItems[0].taxRate == nil)
        #expect(try invoice.totals().total.amount == 2520)
    }
}
