import Foundation
@testable import Invoice_Bird
import InvoiceKit
import PDFKit
import SwiftData
import Testing

/// The rendered PDF, read back with PDFKit: what's printed, in what order, and the pages.
@MainActor
struct InvoicePDFTests {
    private let fixtures = PDFFixtures.self

    private func pdf(_ invoice: Invoice, _ profile: BusinessProfile) throws -> PDFDocument {
        let document = try InvoiceDocument(
            invoice: invoice,
            settings: profile,
            calendar: sydney,
            locale: fixtures.australia,
        )
        return try #require(PDFDocument(data: InvoicePDF.render(document)))
    }

    private func text(_ pdf: PDFDocument, page: Int = 0) -> String {
        pdf.page(at: page)?.string ?? ""
    }

    @Test func `the board's invoice is one A4 page with everything on it, in order`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        let pdf = try pdf(invoice, profile)

        #expect(pdf.pageCount == 1)
        let size = try #require(pdf.page(at: 0)?.bounds(for: .mediaBox).size)
        #expect(Int(size.width) == 595)
        #expect(Int(size.height) == 841)

        let page = text(pdf)
        let inOrder = [
            "Feng Design Studio", "TAX INVOICE", "INV-0042", "Northwind Studio", "21 Dec 2026", "AMOUNT DUE AUD",
            "$2,580.00", "AMOUNT AUD", "Brand identity design", "GST free", "GST 10% on $1,800.00", "Total AUD",
            "BSB 062-000",
            "Thanks for your business.",
        ]
        var cursor = page.startIndex
        for words in inOrder {
            let found = page.range(of: words, range: cursor ..< page.endIndex)
            #expect(found != nil, "\(words) missing or out of order")
            cursor = found?.upperBound ?? cursor
        }
        #expect(page.contains("Page 1") == false, "a one-page invoice has no page number")
    }

    @Test func `an invoice in another currency names it once by the amounts, never beside each one`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        invoice.currencyCode = "USD"
        let page = try text(pdf(invoice, profile))

        #expect(page.contains("AMOUNT DUE USD"))
        #expect(page.contains("AMOUNT USD"))
        #expect(page.contains("Total USD"))
        #expect(page.contains("$2,580.00"))
        #expect(page.contains("USD 2,580") == false, "the code is in the labels, not on every amount")
    }

    @Test func `a Canadian invoice prints GST and PST on their own rows`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        profile.countryCode = "CA"
        profile.currencyCode = "CAD"
        invoice.currencyCode = "CAD"
        let bc = TaxRate(name: "GST", percent: 5)
        bc.secondPart = TaxComponent(name: "PST", percent: 7)
        store.mainContext.insert(bc)
        invoice.sortedItems[0].taxRate = bc
        let document = try InvoiceDocument(
            invoice: invoice,
            settings: profile,
            calendar: sydney,
            locale: Locale(identifier: "en_CA"),
        )
        let page = try #require(PDFDocument(data: InvoicePDF.render(document))?.page(at: 0)?.string)

        #expect(page.contains("INVOICE"))
        #expect(page.contains("TAX INVOICE") == false)
        #expect(page.contains("GST + PST"))
        #expect(page.contains("GST 5% on $1,800.00 $90.00"))
        #expect(page.contains("PST 7% on $1,800.00 $126.00"))
        #expect(page.contains("Total CAD $2,616.00"))
    }

    @Test func `very long notes push the totals onto a page of their own instead of being cut off`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        invoice.notes = (1 ... 40).map { "Note line \($0)." }.joined(separator: "\n")
        let pdf = try pdf(invoice, profile)

        #expect(pdf.pageCount == 2)
        #expect(text(pdf, page: 0).contains("Brand identity design"))
        #expect(text(pdf, page: 1).contains("Total AUD $2,580.00"))
        #expect(text(pdf, page: 1).contains("Note line 40."))
        #expect(text(pdf, page: 1).contains("Page 2 of 2"))
    }

    @Test func `a long invoice breaks across pages, numbered, with the totals after the last line`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        for number in 1 ... 20 {
            invoice.addLine(LineItem(itemDescription: "Extra line \(number)", quantity: 1, unitPrice: 10, taxRate: nil))
        }
        let pdf = try pdf(invoice, profile)

        #expect(pdf.pageCount == 2)
        #expect(text(pdf, page: 0).contains("Page 1 of 2"))
        #expect(text(pdf, page: 0).contains("Total") == false)
        #expect(text(pdf, page: 1).contains("Extra line 20"))
        #expect(text(pdf, page: 1).contains("Total AUD $2,780.00"))
        #expect(text(pdf, page: 1).contains("Page 2 of 2"))
    }

    @Test func `a name prints above its description, and an item without one just prints its description`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        invoice.sortedItems[0].name = "Logo design"
        invoice.addLine(LineItem(name: "Revisions", itemDescription: "", quantity: 1, unitPrice: 10, taxRate: nil))
        let page = try text(pdf(invoice, profile))

        let inOrder = [
            "DESCRIPTION", "Logo design", "Brand identity design", "Website design, per page", "Revisions", "Subtotal",
        ]
        var cursor = page.startIndex
        for words in inOrder {
            let found = page.range(of: words, range: cursor ..< page.endIndex)
            #expect(found != nil, "\(words) missing or out of order")
            cursor = found?.upperBound ?? cursor
        }
    }

    @Test(arguments: InvoiceTemplate.allCases)
    func `items with a name and a long description break across pages with none lost`(template: InvoiceTemplate) throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        for number in 1 ... 20 {
            invoice.addLine(LineItem(
                name: "Item \(number).",
                itemDescription: "First line of \(number)\nSecond line\nEnd of \(number).",
                quantity: 1,
                unitPrice: 10,
                taxRate: nil,
            ))
        }
        let document = try InvoiceDocument(
            invoice: invoice,
            settings: profile,
            calendar: sydney,
            locale: fixtures.australia,
            look: InvoiceLook(template: template, accentColor: nil),
        )
        let pdf = try #require(PDFDocument(data: InvoicePDF.render(document)))
        let pages = (0 ..< pdf.pageCount).map { text(pdf, page: $0) }

        #expect(pages.count == 3)
        for number in 1 ... 20 {
            let home = pages.filter { $0.contains("Item \(number).") }
            #expect(home.count == 1)
            #expect(home.first?.contains("End of \(number).") == true, "item \(number) is split or cut off")
        }
        #expect(pages.last?.contains("Total AUD $2,780.00") == true)
        for (index, page) in pages.enumerated() {
            #expect(page.contains("Page \(index + 1) of \(pages.count)"), "pushed off the page by the rows")
        }
    }

    @Test func `a US business prints on Letter, and a void invoice is stamped`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        profile.paperSize = .letter
        invoice.sentAt = day(2026, 12, 7)
        invoice.voidedAt = day(2026, 12, 8)
        let pdf = try pdf(invoice, profile)

        let size = try #require(pdf.page(at: 0)?.bounds(for: .mediaBox).size)
        #expect(Int(size.width) == 612)
        #expect(Int(size.height) == 792)
        #expect(text(pdf).contains("VOID"))
    }

    @Test func `the Bold template puts the amount due and its due date in the colour block, and the number below it`(
    ) throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        let document = try InvoiceDocument(
            invoice: invoice,
            settings: profile,
            calendar: sydney,
            locale: fixtures.australia,
            look: InvoiceLook(template: .bold, accentColor: "#B42318"),
        )
        let page = try #require(PDFDocument(data: InvoicePDF.render(document))?.page(at: 0)?.string)

        let inOrder = [
            "Feng Design Studio",
            "TAX INVOICE",
            "AMOUNT DUE AUD",
            "$2,580.00",
            "Due 21 Dec 2026",
            "BILL TO",
            "Northwind Studio",
            "INV-0042",
            "AMOUNT AUD",
            "Total AUD",
        ]
        var cursor = page.startIndex
        for words in inOrder {
            let found = page.range(of: words, range: cursor ..< page.endIndex)
            #expect(found != nil, "\(words) missing or out of order")
            cursor = found?.upperBound ?? cursor
        }
        #expect(page.components(separatedBy: "$2,580.00").count == 3, "in the block and as the Total, not a third time")
    }
}
