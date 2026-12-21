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

    // The system's range format sets the dash between thin spaces (U+2009), as Calendar does.

    private func card(_ invoices: [Invoice], today: Date = day(2026, 12, 15)) throws -> CollectedCard {
        try #require(CollectedCard(
            invoices: invoices,
            currencyCode: "AUD",
            today: today,
            calendar: sydney,
            locale: australia,
        ))
    }

    /// A draft: nothing paid.
    private func unpaid(in store: ModelContainer) -> Invoice {
        let draft = paid(500, on: day(2026, 12, 3), in: store)
        draft.paidAt = nil
        draft.sentAt = nil
        return draft
    }

    @Test func `the last 12 months read like the board`() throws {
        let store = try emptyStore()
        let collected = try card([
            paid(40680, on: day(2026, 3, 10), in: store),
            paid(3150, on: day(2026, 12, 2), in: store),
        ])

        #expect(collected.headline(for: .lastTwelveMonths) == "$43,830")
        #expect(
            collected.range(for: .lastTwelveMonths) == "Jan\u{2009}–\u{2009}Dec 2026 (so far)",
            "one year: said once",
        )
        #expect(collected.thisMonth == "$3,150")
        #expect(collected.showsThisMonth(for: .lastTwelveMonths))
        #expect(collected.otherCurrenciesNote == nil)
        let bars = collected.bars(for: .lastTwelveMonths)
        #expect(bars.count == 12)
        #expect(bars.last?.label == "Dec")
        #expect(bars.last?.isCurrent == true)
        #expect(bars.first?.year == "2026", "the year sits under January")
        #expect(bars[1].year == nil)
    }

    @Test func `the periods to pick are the last 12 months, then each year back to the first payment`() throws {
        let store = try emptyStore()
        let collected = try card([paid(100, on: day(2025, 3, 2), in: store)])
        #expect(collected.periods == [.lastTwelveMonths, .year(2026), .year(2025)])
        #expect(collected.periods.map(collected.name(of:)) == ["Last 12 months", "2026", "2025"])
        #expect(try card([unpaid(in: store)]).periods == [.lastTwelveMonths, .year(2026)])
    }

    @Test func `this year so far: its months to date, the rest as slots still ahead`() throws {
        let store = try emptyStore()
        let march = try card(
            [paid(4900, on: day(2027, 2, 10), in: store), paid(1750, on: day(2027, 3, 2), in: store)],
            today: day(2027, 3, 15),
        )
        #expect(march.headline(for: .year(2027)) == "$6,650")
        #expect(march.range(for: .year(2027)) == "Jan\u{2009}–\u{2009}Mar 2027 (so far)")
        #expect(march.showsThisMonth(for: .year(2027)))
        let bars = march.bars(for: .year(2027))
        #expect(bars.count == 12)
        #expect(bars.map(\.isAhead) == Array(repeating: false, count: 3) + Array(repeating: true, count: 9))
        #expect(bars[2].isCurrent)
        #expect(march.months(for: .year(2027)).map(\.name) == ["March 2027", "February 2027", "January 2027"])

        let january = try card([paid(100, on: day(2027, 1, 2), in: store)], today: day(2027, 1, 15))
        #expect(january.range(for: .year(2027)) == "Jan 2027 (so far)")
    }

    @Test func `a past year: all its months, without This month`() throws {
        let store = try emptyStore()
        let collected = try card([
            paid(2400, on: day(2025, 1, 10), in: store),
            paid(4600, on: day(2025, 12, 10), in: store),
            paid(3150, on: day(2026, 12, 2), in: store),
        ])
        #expect(collected.headline(for: .year(2025)) == "$7,000")
        #expect(collected.range(for: .year(2025)) == "Jan\u{2009}–\u{2009}Dec 2025")
        #expect(collected.showsThisMonth(for: .year(2025)) == false)
        #expect(collected.bars(for: .year(2025)).contains(where: \.isAhead) == false)
        let months = collected.months(for: .year(2025))
        #expect(months.count == 12)
        #expect(months.first == .init(name: "December 2025", amount: "$4,600", isCurrent: false, hasPayments: true))
        #expect(months[1] == .init(name: "November 2025", amount: "$0", isCurrent: false, hasPayments: false))
    }

    @Test func `until anything is paid there are no months to list`() throws {
        let store = try emptyStore()
        #expect(try card([unpaid(in: store)]).months(for: .lastTwelveMonths).isEmpty)
    }

    @Test func `a period with no payments lists no months, though earlier ones had some`() throws {
        let store = try emptyStore()
        let collected = try card([paid(100, on: day(2025, 3, 2), in: store)])
        #expect(collected.months(for: .lastTwelveMonths).isEmpty, "Jan to Dec 2026: nothing in")
        #expect(collected.months(for: .year(2025)).count == 12)
    }

    @Test func `a period with payments keeps its months with nothing in`() throws {
        let store = try emptyStore()
        let collected = try card([
            paid(2400, on: day(2026, 2, 10), in: store),
            paid(3150, on: day(2026, 12, 2), in: store),
        ])
        let months = collected.months(for: .lastTwelveMonths)
        #expect(months.count == 12)
        #expect(months.filter(\.hasPayments).map(\.name) == ["December 2026", "February 2026"])
        #expect(months[1] == .init(name: "November 2026", amount: "$0", isCurrent: false, hasPayments: false))
    }

    @Test func `paid only in another currency, there are no months to list either`() throws {
        let store = try emptyStore()
        let collected = try card([paid(900, on: day(2026, 12, 3), currency: "GBP", in: store)])
        #expect(collected.months(for: .lastTwelveMonths).isEmpty)
        #expect(collected.emptyNote(for: .lastTwelveMonths) == "Nothing marked paid in these months")
    }

    @Test func `a year no longer offered shows the last 12 months instead`() throws {
        let store = try emptyStore()
        let collected = try card([paid(100, on: day(2025, 3, 2), in: store)])
        #expect(collected.available(.year(2025)) == .year(2025))
        #expect(collected.available(.year(2024)) == .lastTwelveMonths, "before the first payment")
        #expect(collected.available(.year(2027)) == .lastTwelveMonths, "not started: the clock went back")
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

    @Test func `once a new month starts the last 12 months move on with it`() throws {
        let store = try emptyStore()
        let january = try card([paid(100, on: day(2026, 12, 2), in: store)], today: day(2027, 1, 3))
        #expect(january.range(for: .lastTwelveMonths) == "Feb 2026\u{2009}–\u{2009}Jan 2027 (so far)")
    }

    @Test func `each bar tells VoiceOver its month and what came in, in money`() throws {
        let store = try emptyStore()
        let bars = try card([paid(3150, on: day(2026, 12, 2), in: store)]).bars(for: .lastTwelveMonths)
        let december = try #require(bars.last)
        #expect(december.spokenMonth == "December 2026")
        #expect(december.spokenAmount == "$3,150")
        #expect(bars[10].spokenAmount == "Nothing collected")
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
        let empty = try card([unpaid(in: store)])
        #expect(empty.emptyNote(for: .lastTwelveMonths) == "Nothing marked paid yet")
        #expect(empty.headline(for: .lastTwelveMonths) == "$0")

        let lastYearOnly = try card([paid(100, on: day(2025, 3, 2), in: store)])
        #expect(lastYearOnly.emptyNote(for: .lastTwelveMonths) == "Nothing marked paid in these months")
        #expect(lastYearOnly.emptyNote(for: .year(2025)) == nil)

        let otherCurrencyOnly = try card([paid(100, on: day(2026, 12, 2), currency: "GBP", in: store)])
        #expect(otherCurrencyOnly.emptyNote(for: .lastTwelveMonths) == "Nothing marked paid in these months")
    }
}
