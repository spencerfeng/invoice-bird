import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// What the PDF prints, worked out before anything is drawn (DESIGN.md, PDF; board PDF).
@MainActor
struct InvoiceDocumentTests {
    private let australia = PDFFixtures.australia

    private func boardInvoice(in store: ModelContainer) -> (Invoice, BusinessProfile) {
        PDFFixtures.boardInvoice(in: store)
    }

    func document(_ invoice: Invoice, _ profile: BusinessProfile) throws -> InvoiceDocument {
        try InvoiceDocument(invoice: invoice, settings: profile, calendar: sydney, locale: australia)
    }

    @Test func `the board's invoice prints what the board shows`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        let document = try document(invoice, profile)

        #expect(document.title == "TAX INVOICE")
        #expect(document.number == "INV-0042")
        #expect(document.business.name == "Feng Design Studio")
        #expect(document.business.lines == [
            "12 King St, Sydney NSW 2000",
            "hello@fengdesign.com.au · ABN 12 345 678 901",
        ])
        #expect(document.billTo.name == "Northwind Studio")
        #expect(document.billTo.lines == ["billing@northwind.example", "12 Harbour Street", "Surry Hills NSW 2010"])
        #expect(document.issued == "7 Dec 2026")
        #expect(document.due == "21 Dec 2026")
        #expect(document.amountDue == "$2,580.00")
        #expect(document.taxColumn == "GST")
        #expect(document.lines.map(\.label.title) == ["Brand identity design", "Website design, per page"])
        #expect(document.lines.allSatisfy { !$0.label.hasName && $0.label.detail == nil }, "as before items had names")
        #expect(document.lines.map(\.quantity) == ["1", "4"])
        #expect(document.lines.map(\.rate) == ["$1,800.00", "$150.00"])
        #expect(document.lines.map(\.tax) == ["GST", "GST free"])
        #expect(document.lines.map(\.amount) == ["$1,800.00", "$600.00"])
        #expect(document.amountsNote == "Amounts are exclusive of tax")
        #expect(document.subtotal == "$2,400.00")
        #expect(document.taxRows.map(\.label) == ["GST 10% on $1,800.00", "GST free 0% on $600.00"])
        #expect(document.taxRows.map(\.amount) == ["$180.00", "$0.00"])
        #expect(document.total == "$2,580.00")
        #expect(document.payment == "BSB 062-000, Acc 1234 5678")
        #expect(document.notes == "Thanks for your business. Payment by bank transfer.")
        #expect(document.isVoid == false)
    }

    @Test func `the bill-to block prints the contact and the client's tax ID, from the snapshot once sent`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        invoice.client?.contactName = "Mia Chen"
        invoice.client?.taxID = "98 765 432 109"

        #expect(try document(invoice, profile).billTo.lines == [
            "Mia Chen", "billing@northwind.example", "12 Harbour Street", "Surry Hills NSW 2010", "ABN 98 765 432 109",
        ])

        try invoice.markSent(at: day(2026, 12, 7), settings: profile)
        invoice.client?.contactName = "Someone Else"
        invoice.client?.taxID = nil
        let sent = try document(invoice, profile).billTo.lines
        #expect(sent.first == "Mia Chen")
        #expect(sent.last == "ABN 98 765 432 109")
    }

    @Test func `a Canadian two-part rate prints GST and PST on their own lines`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        profile.countryCode = "CA"
        profile.currencyCode = "CAD"
        invoice.currencyCode = "CAD"
        let bc = TaxRate(name: "GST", percent: 5)
        bc.secondPart = TaxComponent(name: "PST", percent: 7)
        store.mainContext.insert(bc)
        invoice.sortedItems[0].taxRate = bc
        let canada = try InvoiceDocument(
            invoice: invoice,
            settings: profile,
            calendar: sydney,
            locale: Locale(identifier: "en_CA"),
        )

        #expect(canada.title == "INVOICE")
        #expect(canada.taxColumn == "Tax")
        #expect(canada.lines[0].tax == "GST + PST")
        #expect(canada.taxRows.map(\.label) == ["GST 5% on $1,800.00", "PST 7% on $1,800.00", "GST free 0% on $600.00"])
        #expect(canada.taxRows.map(\.amount) == ["$90.00", "$126.00", "$0.00"])
    }

    @Test func `no tax means no tax column, rows or note, and an unregistered business's title is INVOICE`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        profile.notRegistered = true
        invoice.amountsAre = .noTax
        let document = try document(invoice, profile)

        #expect(document.title == "INVOICE")
        #expect(document.taxColumn == nil)
        #expect(document.lines.map(\.tax) == ["", ""])
        #expect(document.taxRows.isEmpty)
        #expect(document.amountsNote == nil)
        #expect(document.total == "$2,400.00")
    }

    @Test func `empty fields are left out, never printed as blanks`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        profile.address = nil
        profile.email = nil
        profile.taxID = "  "
        profile.paymentDetails = ""
        invoice.notes = " "
        invoice.client?.email = nil
        invoice.client?.address = nil
        let document = try document(invoice, profile)

        #expect(document.business.lines.isEmpty)
        #expect(document.billTo.lines.isEmpty)
        #expect(document.payment == nil)
        #expect(document.notes == nil)
    }

    @Test func `a sent invoice prints what was frozen, and the free plan freezes Classic in the chosen colour`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        invoice.templateID = "modern"
        profile.accentColor = "#2457D6"
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)
        invoice.client?.name = "Northwind Pty Ltd"
        invoice.client?.email = "new@northwind.example"

        let document = try document(invoice, profile)

        #expect(invoice.sentWith?.templateID == "classic")
        #expect(invoice.sentWith?.accentColor == "#2457D6")
        #expect(document.template == .classic)
        #expect(document.accent == AccentColor.stored("#2457D6"))
        #expect(document.billTo.name == "Northwind Studio")
        #expect(document.billTo.lines.first == "billing@northwind.example")
    }

    @Test func `a void invoice is stamped`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        invoice.sentAt = day(2026, 12, 7)
        invoice.voidedAt = day(2026, 12, 8)
        #expect(try document(invoice, profile).isVoid)
    }

    @Test func `on Premium a draft prints its own template and colour, darkened if too light for paper`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        invoice.templateID = "modern"
        profile.accentColor = "#FFE066"

        let premium = try InvoiceDocument(invoice: invoice, settings: profile, isPremium: true)
        #expect(premium.template == .modern)
        #expect(premium.accent.contrastOnWhite >= 3)
        #expect(premium.accent != .ink)
    }

    @Test func `after a refund a draft prints Classic in its colour, darkened the same`() throws {
        let store = try emptyStore()
        let (invoice, profile) = boardInvoice(in: store)
        invoice.templateID = "modern"
        profile.accentColor = "#FFE066"

        let premium = try InvoiceDocument(invoice: invoice, settings: profile, isPremium: true)
        let refunded = try InvoiceDocument(invoice: invoice, settings: profile, isPremium: false)
        #expect(refunded.template == .classic, "the template was Premium's")
        #expect(refunded.accent == premium.accent, "the colour is free, so it stays")
        #expect(profile.accentColor == "#FFE066", "nothing chosen is lost")
    }
}

extension InvoiceDocumentTests {
    @Test func `a price prints the decimals it has, from the currency's own up to four`() throws {
        let store = try emptyStore()
        let (invoice, profile) = PDFFixtures.boardInvoice(in: store)
        invoice.sortedItems[0].quantity = 10
        invoice.sortedItems[0].unitPrice = try #require(Decimal(string: "90.909"))
        let document = try document(invoice, profile)
        #expect(document.lines.map(\.rate) == ["$90.909", "$150.00"])
        #expect(document.lines.map(\.amount) == ["$909.09", "$600.00"])

        profile.currencyCode = "JPY"
        invoice.currencyCode = "JPY"
        invoice.sortedItems[0].unitPrice = try #require(Decimal(string: "90.9"))
        #expect(try self.document(invoice, profile).lines.map(\.rate) == ["¥90.9", "¥150"])

        // No short symbol: just the number.
        invoice.currencyCode = "CHF"
        invoice.sortedItems[0].unitPrice = try #require(Decimal(string: "90.909"))
        #expect(try self.document(invoice, profile).lines.map(\.rate) == ["90.909", "150.00"])
    }
}

/// No tax on one line of an invoice that charges tax (Spencer, 2026-12-23).
extension InvoiceDocumentTests {
    @Test(arguments: [AmountsAre.exclusive, .inclusive])
    func `a line with no tax prints No tax and gets no totals row, sent or not`(amountsAre: AmountsAre) throws {
        let store = try emptyStore()
        let (invoice, profile) = PDFFixtures.boardInvoice(in: store)
        invoice.amountsAre = amountsAre
        invoice.addLine(LineItem(itemDescription: "Council permit fee", quantity: 1, unitPrice: 120, taxRate: nil))

        for isSent in [false, true] {
            if isSent {
                try invoice.markSent(at: day(2026, 12, 7), settings: profile)
            }
            let document = try document(invoice, profile)
            #expect(document.taxColumn == "GST")
            #expect(document.lines.map(\.tax) == ["GST", "GST free", "No tax"])
            #expect(document.taxRows.count == 2)
            #expect(document.taxRows.map(\.amount) == [amountsAre == .exclusive ? "$180.00" : "$163.64", "$0.00"])
            #expect(document.taxRows.map(\.label) == (amountsAre == .exclusive
                    ? ["GST 10% on $1,800.00", "GST free 0% on $600.00"]
                    : ["Includes GST 10% on $1,636.36", "Includes GST free 0% on $600.00"]))
            #expect(document.subtotal == "$2,520.00", "the lines' amounts as printed")
            #expect(document.total == (amountsAre == .exclusive ? "$2,700.00" : "$2,520.00"))
        }
    }
}
