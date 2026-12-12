import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct InvoiceTotalsModelTests {
    @Test func `stored lines total like the PDF board`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let gst = TaxRate(name: "GST", percent: 10)
        let gstFree = TaxRate(name: "GST free", percent: 0)
        let invoice = sampleInvoice(in: store)
        context.insert(gst)
        context.insert(gstFree)
        invoice.addLine(LineItem(itemDescription: "Brand identity design", quantity: 1, unitPrice: 1800, taxRate: gst))
        invoice.addLine(LineItem(
            itemDescription: "Website design, per page",
            quantity: 4,
            unitPrice: 150,
            taxRate: gstFree,
        ))

        let totals = try invoice.totals()
        let aud = try #require(Currency(code: "AUD"))
        #expect(totals.subtotal == Money(2400, currency: aud))
        #expect(totals.taxLines == [
            TaxLine(
                name: "GST",
                percent: 10,
                amount: Money(180, currency: aud),
                taxableAmount: Money(1800, currency: aud),
            ),
            TaxLine(
                name: "GST free",
                percent: 0,
                amount: Money(0, currency: aud),
                taxableAmount: Money(600, currency: aud),
            ),
        ])
        #expect(totals.total == Money(2580, currency: aud))
    }

    @Test func `editing a rate changes drafts but never a sent invoice`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let profile = BusinessProfile(name: "Incremental Digital")
        let gst = TaxRate(name: "GST", percent: 10)
        let invoice = sampleInvoice(in: store)
        context.insert(profile)
        context.insert(gst)
        invoice.addLine(LineItem(itemDescription: "Brand identity design", quantity: 1, unitPrice: 1000, taxRate: gst))

        gst.percent = 15
        #expect(try invoice.totals().total.amount == 1150)

        try invoice.markSent(at: day(2026, 12, 7), settings: profile)
        gst.percent = 20
        gst.name = "VAT"
        #expect(try invoice.totals().total.amount == 1150)
        #expect(try invoice.totals().taxLines.map(\.name) == ["GST"])
    }

    @Test func `marking not sent makes it follow the rate again`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let profile = BusinessProfile(name: "Incremental Digital")
        let gst = TaxRate(name: "GST", percent: 10)
        let invoice = sampleInvoice(in: store)
        context.insert(profile)
        context.insert(gst)
        invoice.addLine(LineItem(itemDescription: "Brand identity design", quantity: 1, unitPrice: 1000, taxRate: gst))
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)
        gst.percent = 20

        try invoice.markNotSent()
        #expect(try invoice.totals().total.amount == 1200)
    }

    @Test func `an invoice without a known currency can't be totalled`() throws {
        let store = try emptyStore()
        let invoice = Invoice(
            number: "INV-0042", currencyCode: "", issueDate: day(2026, 12, 7), dueDate: day(2026, 12, 21),
        )
        #expect(throws: Invoice.TotalsError.unknownCurrency("")) { try invoice.totals() }
    }

    @Test func `a rate picked for a line after sending is frozen as it is then`() throws {
        let store = try emptyStore()
        let (profile, gst, invoice) = invoiceWithRate(in: store)
        let line = LineItem(itemDescription: "Extra", quantity: 1, unitPrice: 1000, taxRate: nil)
        invoice.addLine(line)
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)

        line.setTaxRate(gst)
        gst.percent = 20
        #expect(try invoice.totals().total.amount == 1100)
    }

    @Test func `a line added after sending is frozen as it is then`() throws {
        let store = try emptyStore()
        let (profile, gst, invoice) = invoiceWithRate(in: store)
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)

        invoice.addLine(LineItem(itemDescription: "Extra", quantity: 1, unitPrice: 1000, taxRate: gst))
        gst.percent = 20
        #expect(try invoice.totals().total.amount == 1100)
    }

    @Test func `a sent line without a rate stays without tax`() throws {
        let store = try emptyStore()
        let (profile, gst, invoice) = invoiceWithRate(in: store)
        let line = LineItem(itemDescription: "Extra", quantity: 1, unitPrice: 1000, taxRate: nil)
        invoice.addLine(line)
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)

        line.taxRate = gst
        #expect(try invoice.totals().total.amount == 1000)
    }

    /// A profile, a GST 10% rate and an empty AUD draft due 21 Dec 2026.
    private func invoiceWithRate(in store: ModelContainer) -> (BusinessProfile, TaxRate, Invoice) {
        let profile = BusinessProfile(name: "Incremental Digital")
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(profile)
        store.mainContext.insert(gst)
        let invoice = sampleInvoice(in: store)
        return (profile, gst, invoice)
    }
}
