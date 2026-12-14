import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct InvoiceListTests {
    private let australia = Locale(identifier: "en_AU")

    /// The board's five invoices on 30 Dec 2026: sent, overdue (due 21 Dec), draft, paid and sent.
    private func boardInvoices(in store: ModelContainer) -> [Invoice] {
        func invoice(_ number: String, _ client: String, issued: Date, due: Date, price: Decimal) -> Invoice {
            let invoice = Invoice(number: number, currencyCode: "AUD", issueDate: issued, dueDate: due)
            store.mainContext.insert(invoice)
            let owner = Client(name: client)
            store.mainContext.insert(owner)
            invoice.client = owner
            invoice.addLine(LineItem(itemDescription: "Work", quantity: 1, unitPrice: price, taxRate: nil))
            invoice.updatedAt = issued
            return invoice
        }
        let sent = invoice("INV-0042", "Northwind Studio", issued: day(2026, 12, 20), due: day(2027, 1, 3), price: 2580)
        sent.sentAt = day(2026, 12, 20)
        let overdue = invoice(
            "INV-0041",
            "Harbor & Pine",
            issued: day(2026, 12, 7),
            due: day(2026, 12, 21),
            price: 1200,
        )
        overdue.sentAt = day(2026, 12, 7)
        let draft = invoice("INV-0043", "Lumen Coffee", issued: day(2026, 12, 30), due: day(2027, 1, 13), price: 680)
        draft.updatedAt = day(2026, 12, 30)
        let paid = invoice("INV-0040", "Okafor Legal", issued: day(2026, 11, 14), due: day(2026, 11, 28), price: 3150)
        paid.sentAt = day(2026, 11, 14)
        paid.paidAt = day(2026, 11, 28)
        let void = invoice("INV-0038", "Bright Path Co.", issued: day(2026, 11, 1), due: day(2026, 11, 15), price: 450)
        void.sentAt = day(2026, 11, 1)
        void.voidedAt = day(2026, 11, 2)
        return [sent, overdue, draft, paid, void]
    }

    private func list(_ invoices: [Invoice], _ filter: InvoiceFilter = .all, search: String = "") -> InvoiceList {
        InvoiceList(
            invoices: invoices,
            filter: filter,
            search: search,
            today: day(2026, 12, 30),
            calendar: sydney,
            locale: australia,
        )
    }

    @Test func `rows read like the board, newest first`() throws {
        let store = try emptyStore()
        let rows = list(boardInvoices(in: store)).rows

        #expect(rows.map(\.number) == ["INV-0043", "INV-0042", "INV-0041", "INV-0040", "INV-0038"])
        #expect(rows.map(\.caption) == [
            "INV-0043 · Draft · edited today",
            "INV-0042 · Sent · due 3 Jan",
            "INV-0041 · Overdue 9 days",
            "INV-0040 · Paid 28 Nov",
            "INV-0038 · Void",
        ])
        #expect(rows[0].clientName == "Lumen Coffee")
        #expect(rows[0].amount == "$680.00")
        #expect(rows[2].status == .overdue)
    }

    @Test func `the chips filter by status, void under All only`() throws {
        let store = try emptyStore()
        let invoices = boardInvoices(in: store)
        #expect(list(invoices, .unpaid).rows.map(\.number) == ["INV-0042", "INV-0041"])
        #expect(list(invoices, .draft).rows.map(\.number) == ["INV-0043"])
        #expect(list(invoices, .paid).rows.map(\.number) == ["INV-0040"])
    }

    @Test func `search matches the client or the number`() throws {
        let store = try emptyStore()
        let invoices = boardInvoices(in: store)
        #expect(list(invoices, search: "harbor").rows.map(\.number) == ["INV-0041"])
        #expect(list(invoices, search: "0040").rows.map(\.number) == ["INV-0040"])
    }

    @Test func `the tiles add up what's owed, overdue and drafts, in whole amounts`() throws {
        let store = try emptyStore()
        let tiles = list(boardInvoices(in: store)).tiles(yourCurrency: Currency(code: "AUD"))
        #expect(tiles.outstanding == "$3,780")
        #expect(tiles.overdue == "$1,200")
        #expect(tiles.hasOverdue)
        #expect(tiles.drafts == "1")
    }

    @Test func `tiles show each currency, your own first, and zero in yours when nothing is owed`() throws {
        let store = try emptyStore()
        let euro = Invoice(
            number: "INV-0050",
            currencyCode: "EUR",
            issueDate: day(2026, 12, 1),
            dueDate: day(2026, 12, 31),
        )
        store.mainContext.insert(euro)
        euro.addLine(LineItem(itemDescription: "Work", quantity: 1, unitPrice: 300, taxRate: nil))
        euro.sentAt = day(2026, 12, 1)
        let invoices = boardInvoices(in: store) + [euro]

        let tiles = list(invoices).tiles(yourCurrency: Currency(code: "AUD"))
        #expect(tiles.outstanding == "$3,780 + EUR\u{00A0}300")

        let none = list([]).tiles(yourCurrency: Currency(code: "AUD"))
        #expect(none.outstanding == "$0")
        #expect(none.hasOverdue == false)
        #expect(none.drafts == "0")
    }
}
