import Foundation
@testable import Invoice_Bird
import SwiftData
import Testing

/// The sheets opened from an invoice's screen that Invoices and Clients present, so folding or unfolding the
/// iPhone Duo, which swaps the list beside its detail for the phone's stack, doesn't close them.
@MainActor
struct DetailSheetsTests {
    /// INV-0042 for Northwind Studio, sent on 8 Dec 2026.
    private func sentInvoice(in store: ModelContainer) throws -> Invoice {
        let profile = BusinessProfile(name: "Feng Design")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        store.mainContext.insert(profile)
        let client = Client(name: "Northwind Studio")
        store.mainContext.insert(client)
        let invoice = sampleInvoice(in: store)
        invoice.client = client
        invoice.addLine(LineItem(itemDescription: "Brand identity design", quantity: 1, unitPrice: 2580, taxRate: nil))
        try invoice.markSent(at: day(2026, 12, 8), settings: profile)
        try store.mainContext.save()
        return invoice
    }

    @Test func `opening Mark paid starts on today and keeps the date picked, which marks the invoice paid and closes it`(
    ) throws {
        let store = try emptyStore()
        let invoice = try sentInvoice(in: store)
        let sheets = DetailSheets()

        sheets.markPaid(invoice, today: day(2026, 12, 21))
        #expect(sheets.markingPaid?.date == day(2026, 12, 21))
        sheets.markingPaid?.date = day(2026, 12, 18)
        try sheets.confirmMarkPaid(in: store.mainContext)

        #expect(invoice.paidAt == day(2026, 12, 18))
        #expect(store.mainContext.hasChanges == false, "saved")
        #expect(sheets.markingPaid == nil)
    }

    @Test func `a Mark paid that can't happen still closes, leaving the invoice as it was`() throws {
        let store = try emptyStore()
        let invoice = try sentInvoice(in: store)
        try invoice.void(at: day(2026, 12, 20)) // voided on another device while the sheet was open
        let sheets = DetailSheets()

        sheets.markPaid(invoice, today: day(2026, 12, 21))
        #expect(throws: (any Error).self) { try sheets.confirmMarkPaid(in: store.mainContext) }

        #expect(invoice.paidAt == nil)
        #expect(sheets.markingPaid == nil)
    }

    @Test func `closing Mark paid without confirming changes nothing, and it opens on today again`() throws {
        let store = try emptyStore()
        let invoice = try sentInvoice(in: store)
        let sheets = DetailSheets()

        sheets.markPaid(invoice, today: day(2026, 12, 21))
        sheets.markingPaid?.date = day(2026, 12, 18)
        sheets.markingPaid = nil // ✕, or dragged down
        sheets.markPaid(invoice, today: day(2026, 12, 22))

        #expect(sheets.markingPaid?.date == day(2026, 12, 22), "not the date picked before")
        #expect(invoice.paidAt == nil)
    }

    // MARK: Sending

    @Test func `tapping Send invoice hands the flow the invoice, its business and how to send`() throws {
        let store = try emptyStore()
        let invoice = try sentInvoice(in: store)
        let settings = try #require(try BusinessProfile.current(in: store.mainContext))
        let sheets = DetailSheets()

        sheets.send(.sendAnotherWay, invoice: invoice, settings: settings, pdf: nil)

        #expect(sheets.sending?.invoice === invoice)
        #expect(sheets.sending?.settings === settings)
        #expect(sheets.sending?.request == .sendAnotherWay)
    }
}
