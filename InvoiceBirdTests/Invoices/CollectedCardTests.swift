import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// The Invoices "Collected" card (board Invoices): which invoices count, and how it reads.
@MainActor
struct CollectedCardTests {
    private let australia = Locale(identifier: "en_AU")

    /// A paid invoice for `amount`, paid on `paidAt`.
    private func paid(
        _ amount: Decimal,
        on paidAt: Date,
        currency: String = "AUD",
        in store: ModelContainer,
    ) -> Invoice {
        let invoice = Invoice(
            number: "INV-\(UUID().uuidString.prefix(4))",
            currencyCode: currency,
            issueDate: paidAt,
            dueDate: paidAt,
        )
        store.mainContext.insert(invoice)
        invoice.addLine(LineItem(itemDescription: "Work", quantity: 1, unitPrice: amount, taxRate: nil))
        invoice.amountsAre = .noTax
        invoice.sentAt = paidAt
        invoice.paidAt = paidAt
        return invoice
    }

    private func card(_ invoices: [Invoice], today: Date = day(2026, 12, 15)) throws -> CollectedCard {
        try #require(CollectedCard(
            invoices: invoices,
            currencyCode: "AUD",
            today: today,
            calendar: sydney,
            locale: australia,
        ))
    }

    @Test func `it reads like the board`() throws {
        let store = try emptyStore()
        let invoices = [
            paid(40680, on: day(2026, 3, 10), in: store),
            paid(3150, on: day(2026, 12, 2), in: store),
        ]
        let collected = try card(invoices)

        #expect(collected.headline(endingWith: collected.lastIndex) == "$43,830")
        #expect(collected.range(endingWith: collected.lastIndex) == "Jan 2026 – Dec 2026 (so far)")
        #expect(collected.thisMonth == "$3,150")
        #expect(collected.otherCurrenciesNote == nil)
        #expect(collected.bars.last?.label == "Dec")
        #expect(collected.bars.last?.isCurrent == true)
        #expect(collected.bars.last { $0.label == "Jan" }?.year == "2026", "the year sits under each January")
        #expect(collected.bars.first { $0.label == "Feb" }?.year == nil)
    }

    @Test func `home's glance shows the newest 12 months and says which they are`() throws {
        let store = try emptyStore()
        let collected = try card([
            paid(100, on: day(2025, 1, 5), in: store),
            paid(3150, on: day(2026, 12, 2), in: store),
        ])
        #expect(collected.newestBars.map(\.spokenMonth).first == "January 2026")
        #expect(collected.newestBars.map(\.spokenMonth).last == "December 2026")
        #expect(collected.newestBars.count == 12)
        #expect(collected.glanceCaption == "Last 12 months")

        let lastYearOnly = try card([paid(100, on: day(2025, 3, 2), in: store)])
        #expect(lastYearOnly.glanceCaption == "No payments in the last 12 months")
        let draft = paid(500, on: day(2026, 12, 3), in: store)
        draft.paidAt = nil
        draft.sentAt = nil
        #expect(try card([draft]).glanceCaption == "No payments yet")
    }

    @Test func `the Collected screen lists every month, newest first, in whole money`() throws {
        let store = try emptyStore()
        let collected = try card([
            paid(40680, on: day(2026, 3, 10), in: store),
            paid(3150, on: day(2026, 12, 2), in: store),
        ])
        let months = collected.months
        #expect(months.count == collected.bars.count)
        #expect(months.first == .init(name: "December 2026", amount: "$3,150", isCurrent: true, hasPayments: true))
        #expect(months[1] == .init(name: "November 2026", amount: "$0", isCurrent: false, hasPayments: false))
        #expect(months.first { $0.name == "March 2026" }?.amount == "$40,680")
    }

    @Test func `until anything is paid the Collected screen has no months to list`() throws {
        let store = try emptyStore()
        let draft = paid(500, on: day(2026, 12, 3), in: store)
        draft.paidAt = nil
        draft.sentAt = nil
        #expect(try card([draft]).months.isEmpty)
        #expect(try card([paid(100, on: day(2025, 3, 2), in: store)]).months.count == 24, "paid long ago: listed")
    }

    @Test func `only paid invoices count: marked unpaid or void leaves the total, archived clients' still count`(
    ) throws {
        let store = try emptyStore()
        let unpaid = paid(500, on: day(2026, 12, 3), in: store)
        try unpaid.markUnpaid()
        let void = paid(700, on: day(2026, 12, 4), in: store)
        try void.markUnpaid()
        try void.void(at: day(2026, 12, 5))
        let archivedClient = paid(1200, on: day(2026, 12, 6), in: store)
        let client = Client(name: "Old Co")
        client.isArchived = true
        store.mainContext.insert(client)
        archivedClient.client = client

        #expect(try card([unpaid, void, archivedClient]).thisMonth == "$1,200")
    }

    @Test func `once a new month starts the newest 12 months move on with it`() throws {
        let store = try emptyStore()
        let invoices = [paid(100, on: day(2026, 12, 2), in: store)]
        #expect(try card(invoices).latestWindowStart == sydney.startOfDay(for: day(2026, 1, 1)))
        let january = try card(invoices, today: day(2027, 1, 3))
        #expect(january.latestWindowStart == sydney.startOfDay(for: day(2026, 2, 1)))
        #expect(january.range(endingWith: january.lastIndex) == "Feb 2026 – Jan 2027 (so far)")
    }

    @Test func `each bar tells VoiceOver its month and what came in, in money`() throws {
        let store = try emptyStore()
        let collected = try card([paid(3150, on: day(2026, 12, 2), in: store)])
        let december = try #require(collected.bars.last)
        #expect(december.spokenMonth == "December 2026")
        #expect(december.spokenAmount == "$3,150")
        #expect(collected.bars[collected.lastIndex - 1].spokenAmount == "Nothing collected")
    }

    @Test func `invoices in another currency are left out, and the card says so`() throws {
        let store = try emptyStore()
        let collected = try card([
            paid(1000, on: day(2026, 12, 2), in: store),
            paid(900, on: day(2026, 12, 3), currency: "GBP", in: store),
        ])
        #expect(collected.thisMonth == "$1,000")
        #expect(collected.otherCurrenciesNote == "In AUD. Invoices in other currencies aren't included.")
    }

    @Test func `an empty chart says whether nothing's been paid yet or just not in the months showing`() throws {
        let store = try emptyStore()
        let draft = paid(500, on: day(2026, 12, 3), in: store)
        draft.paidAt = nil
        draft.sentAt = nil
        let empty = try card([draft])
        #expect(empty.emptyNote(endingWith: empty.lastIndex) == "No payments yet")
        #expect(empty.headline(endingWith: empty.lastIndex) == "$0")

        let lastYearOnly = try card([paid(100, on: day(2025, 3, 2), in: store)])
        #expect(lastYearOnly.emptyNote(endingWith: lastYearOnly.lastIndex) == "No payments in these months")
        #expect(
            lastYearOnly.emptyNote(endingWith: lastYearOnly.lastIndex - 10) == nil,
            "Mar 2025 – Feb 2026 is showing",
        )

        let otherCurrencyOnly = try card([paid(100, on: day(2026, 12, 2), currency: "GBP", in: store)])
        #expect(otherCurrencyOnly.emptyNote(endingWith: otherCurrencyOnly.lastIndex) == "No payments in these months")
    }

    @Test func `the headline follows the month nearest the chart's leading edge, not the one before it`() throws {
        let store = try emptyStore()
        let collected = try card([paid(13.2, on: day(2026, 12, 16), in: store)])
        // Scrolled right to the end, Swift Charts can stop a few hours short of 1 January.
        let justBefore = try #require(sydney.date(
            byAdding: .hour,
            value: -6,
            to: sydney.startOfDay(for: day(2026, 1, 1)),
        ))
        #expect(collected.lastShown(scrolledTo: justBefore) == collected.lastIndex)
        #expect(collected
            .range(endingWith: collected.lastShown(scrolledTo: justBefore)) == "Jan 2026 – Dec 2026 (so far)")
        #expect(collected.headline(endingWith: collected.lastShown(scrolledTo: justBefore)) == "$13")
        #expect(collected.lastShown(scrolledTo: day(2026, 1, 2)) == collected.lastIndex)
        #expect(collected.lastShown(scrolledTo: day(2025, 12, 5)) == collected.lastIndex - 1)
    }

    @Test func `the chart's visible length fits inside every 12 months, so the newest 12 can be shown whole`() throws {
        var start = sydney.startOfDay(for: day(2024, 1, 1))
        for _ in 0 ..< 48 {
            let end = try #require(sydney.date(byAdding: .month, value: 12, to: start))
            #expect(CollectedCard.visibleLength <= end.timeIntervalSince(start), "12 months from \(start)")
            #expect(CollectedCard.visibleLength > end.timeIntervalSince(start) - 2 * 86400, "no more than a day short")
            start = try #require(sydney.date(byAdding: .month, value: 1, to: start))
        }
    }
}
