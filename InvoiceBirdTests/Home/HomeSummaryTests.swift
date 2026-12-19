import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct HomeSummaryTests {
    private func summary(_ invoices: [Invoice]) -> HomeSummary {
        HomeSummary(
            invoices: invoices,
            yourCurrency: Currency(code: "AUD"),
            today: day(2026, 12, 30),
            calendar: sydney,
            locale: Locale(identifier: "en_AU"),
        )
    }

    @Test func `the tiles add up what's owed and overdue, with how many invoices, and count drafts, each opening its chip; overdue is an alert`(
    ) throws {
        let store = try emptyStore()
        let tiles = summary(boardInvoices(in: store))
        #expect(tiles.outstanding == HomeSummary.Tile(
            title: "Outstanding",
            amount: "$3,780",
            caption: "2 invoices",
            chip: .unpaid,
        ))
        #expect(tiles.overdue == HomeSummary.Tile(
            title: "Overdue",
            amount: "$1,200",
            caption: "1 invoice",
            chip: .overdue,
            isAlert: true,
        ))
        #expect(tiles.drafts == HomeSummary.Tile(title: "Drafts", amount: "1", caption: "not sent", chip: .draft))
    }

    @Test func `an invoice owed for years still counts: the tiles cover all time`() throws {
        let store = try emptyStore()
        let old = Invoice(
            number: "INV-0001",
            currencyCode: "AUD",
            issueDate: day(2023, 3, 1),
            dueDate: day(2023, 3, 15),
        )
        store.mainContext.insert(old)
        old.addLine(LineItem(itemDescription: "Work", quantity: 1, unitPrice: 500, taxRate: nil))
        old.sentAt = day(2023, 3, 1)

        let tiles = summary(boardInvoices(in: store) + [old])
        #expect(tiles.outstanding == HomeSummary.Tile(
            title: "Outstanding",
            amount: "$4,280",
            caption: "3 invoices",
            chip: .unpaid,
        ))
        #expect(tiles.overdue == HomeSummary.Tile(
            title: "Overdue",
            amount: "$1,700",
            caption: "2 invoices",
            chip: .overdue,
            isAlert: true,
        ))
    }

    @Test func `the tiles show each currency, your own first, and count every currency's invoices`() throws {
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

        let tiles = summary(boardInvoices(in: store) + [euro])
        #expect(tiles.outstanding == HomeSummary.Tile(
            title: "Outstanding",
            amount: "$3,780 + EUR\u{00A0}300",
            caption: "3 invoices",
            chip: .unpaid,
        ))
    }

    @Test func `with nothing owed the tiles read zero in your currency, and nothing is an alert`() {
        let tiles = summary([])
        #expect(tiles.outstanding == HomeSummary.Tile(
            title: "Outstanding",
            amount: "$0",
            caption: "0 invoices",
            chip: .unpaid,
        ))
        #expect(tiles.overdue == HomeSummary.Tile(
            title: "Overdue",
            amount: "$0",
            caption: "0 invoices",
            chip: .overdue,
        ))
        #expect(tiles.drafts == HomeSummary.Tile(title: "Drafts", amount: "0", caption: "not sent", chip: .draft))
    }

    @Test func `the tiles come in order: Outstanding, Overdue, Drafts`() {
        #expect(summary([]).tiles.map(\.title) == ["Outstanding", "Overdue", "Drafts"])
    }
}
