import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Duplicate, editing a sent invoice, and New invoice for a client.
extension InvoiceEditorModelTests {
    @Test func `duplicating copies the lines but gets a new number and no sent or paid dates`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        first.client = client(in: store)
        first.lines = [line(), line("Website design, per page", 4, 150)]
        first.amountsAre = .inclusive
        first.notes = "Thanks!"
        let original = try first.save(now: day(2026, 12, 7))
        original.sentAt = day(2026, 12, 7)
        original.paidAt = day(2026, 12, 20)
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))

        let copy = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            duplicating: original,
            today: day(2026, 12, 30),
            calendar: sydney,
        )

        #expect(copy.isNew)
        #expect(copy.number == "INV-0043")
        #expect(copy.client === original.client)
        #expect(copy.lines.map(\.description) == ["Brand identity design", "Website design, per page"])
        #expect(copy.amountsAre == .inclusive)
        #expect(copy.notes == "Thanks!")
        #expect(sydney.isDate(copy.issueDate, inSameDayAs: day(2026, 12, 30)))
        #expect(try store.mainContext.fetch(FetchDescriptor<Invoice>()).count == 1)

        let duplicate = try copy.save(now: day(2026, 12, 30))
        #expect(duplicate !== original)
        #expect(duplicate.sentAt == nil)
        #expect(duplicate.paidAt == nil)
        #expect(duplicate.sortedItems.count == 2)
        #expect(original.sortedItems.count == 2)
    }

    @Test func `editing a sent invoice keeps it sent, with the edited version and its own tax`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        first.client = client(in: store)
        first.lines = [line(rate: gst)]
        let invoice = try first.save(now: day(2026, 12, 7))
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)

        invoice.client?.name = "Northwind Pty Ltd"
        gst.percent = 15
        let editor = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            invoice: invoice,
            calendar: sydney,
        )
        editor.lines[0].quantity = 2
        try editor.save(now: day(2026, 12, 9))

        #expect(invoice.sentAt == day(2026, 12, 7))
        #expect(invoice.sentWith?.client?.name == "Northwind Pty Ltd")
        #expect(invoice.sortedItems.first?.frozenTaxParts?.combinedPercent == 10)
        #expect(invoice.sortedItems.first?.quantity == 2)
        #expect(invoice.updatedAt == day(2026, 12, 9))
    }

    @Test func `a new invoice for a client starts with that client`() throws {
        let store = try emptyStore()
        let profile = settings(in: store)
        let northwind = client(in: store)
        let editor = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            today: day(2026, 12, 7),
            calendar: sydney,
            client: northwind,
        )
        #expect(editor.client === northwind)
        #expect(editor.isNew)
    }

    @Test func `a duplicate keeps the original's currency even after Settings changes it`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        first.client = client(in: store)
        first.lines = [line()]
        let original = try first.save(now: day(2026, 12, 7))
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        profile.currencyCode = "GBP"

        let copy = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            duplicating: original,
            today: day(2026, 12, 30),
            calendar: sydney,
        )

        #expect(try copy.save(now: day(2026, 12, 30)).currencyCode == "AUD")
    }

    @Test func `saving with nothing changed leaves the invoice as it was`() throws {
        let store = try emptyStore()
        let first = newEditor(in: store)
        first.client = client(in: store)
        first.lines = [line()]
        let invoice = try first.save(now: day(2026, 12, 7))
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))
        try invoice.markSent(at: day(2026, 12, 8), settings: profile)

        let untouched = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            invoice: invoice,
            calendar: sydney,
        )
        try untouched.save(now: day(2026, 12, 9))
        #expect(invoice.updatedAt == day(2026, 12, 7))

        let edited = InvoiceEditorModel(
            context: store.mainContext,
            settings: profile,
            invoice: invoice,
            calendar: sydney,
        )
        edited.notes = "Paid by card"
        try edited.save(now: day(2026, 12, 10))
        #expect(invoice.updatedAt == day(2026, 12, 10))
    }
}
