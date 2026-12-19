import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct InvoiceListTests {
    private let australia = Locale(identifier: "en_AU")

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

    @Test func `the chips filter by status, paid and void under All only`() throws {
        let store = try emptyStore()
        let invoices = boardInvoices(in: store)
        #expect(list(invoices, .unpaid).rows.map(\.number) == ["INV-0042", "INV-0041"])
        #expect(list(invoices, .draft).rows.map(\.number) == ["INV-0043"])
        #expect(list(invoices, .overdue).rows.map(\.number) == ["INV-0041"])
    }

    @Test func `search matches the client or the number`() throws {
        let store = try emptyStore()
        let invoices = boardInvoices(in: store)
        #expect(list(invoices, search: "harbor").rows.map(\.number) == ["INV-0041"])
        #expect(list(invoices, search: "0040").rows.map(\.number) == ["INV-0040"])
    }
}
