import Foundation
@testable import InvoiceKit
import Testing

/// The Invoices "Collected" card (DESIGN.md › Invoices; board Invoices): money in, by the month it was paid.
struct CollectedIncomeTests {
    private func income(_ payments: [CollectedIncome.Payment], today: String = "2026-12-15") -> CollectedIncome {
        CollectedIncome(payments: payments, currency: .aud, today: day(today), calendar: sydney)
    }

    @Test func `payments add up by the month they were paid in, in the user's time zone`() {
        let collected = income([
            .init(paidAt: day("2026-11-03"), total: aud("1000")),
            .init(paidAt: day("2026-11-20"), total: aud("500")),
            // 11:30 pm on 30 November in Sydney is still November there, though it's already December in some places.
            .init(paidAt: sydneyTime("2026-11-30T23:30"), total: aud("250")),
            .init(paidAt: day("2026-12-02"), total: aud("3150")),
        ])

        #expect(collected.months.count == 24, "at least 24 months, ending this month")
        #expect(collected.months.last?.start == sydneyTime("2026-12-01T00:00"))
        #expect(collected.months.first?.start == sydneyTime("2025-01-01T00:00"))
        #expect(collected.months.last?.isCurrent == true)
        #expect(collected.months[22].total == aud("1750"))
        #expect(collected.thisMonth == aud("3150"))
        #expect(collected.months.filter { $0.total != aud("0") }.count == 2)
    }

    @Test func `only the default currency is counted, and the card says others are left out`() {
        let collected = income([
            .init(paidAt: day("2026-12-02"), total: aud("100")),
            .init(paidAt: day("2026-12-03"), total: gbp("900")),
        ])
        #expect(collected.thisMonth == aud("100"))
        #expect(collected.leavesOutOtherCurrencies)
        #expect(income([.init(paidAt: day("2026-12-02"), total: aud("100"))]).leavesOutOtherCurrencies == false)
    }

    @Test func `a payment older than two years stretches the chart back to its month`() {
        let collected = income([.init(paidAt: day("2023-06-10"), total: aud("700"))])
        #expect(collected.months.first?.start == sydneyTime("2023-06-01T00:00"))
        #expect(collected.months.first?.total == aud("700"))
        #expect(collected.months.count == 43)
    }

    @Test func `the headline is the 12 months showing, and says so far while this month is one of them`() {
        let collected = income([
            .init(paidAt: day("2025-12-10"), total: aud("400")),
            .init(paidAt: day("2026-01-10"), total: aud("1000")),
            .init(paidAt: day("2026-12-02"), total: aud("3150")),
        ])

        let latest = collected.window(endingWith: collected.months.count - 1)
        #expect(latest.total == aud("4150"))
        #expect(latest.first.start == sydneyTime("2026-01-01T00:00"))
        #expect(latest.last.start == sydneyTime("2026-12-01T00:00"))
        #expect(latest.includesThisMonth)

        let yearBefore = collected.window(endingWith: collected.months.count - 2)
        #expect(yearBefore.total == aud("1400"))
        #expect(yearBefore.includesThisMonth == false)

        let tooEarly = collected.window(endingWith: 3)
        #expect(tooEarly.first.start == collected.months[0].start, "never past the oldest month")
        #expect(tooEarly.months.count == 12)
    }

    @Test func `the years to pick go from this year back to the first payment's`() {
        #expect(income([.init(paidAt: day("2023-06-10"), total: aud("700"))]).years == [2026, 2025, 2024, 2023])
        #expect(income([]).years == [2026], "this year even before anything is paid")
        #expect(
            income([.init(paidAt: day("2023-06-10"), total: gbp("700"))]).years == [2026],
            "a payment left out (another currency) adds no year",
        )
    }

    @Test func `a year adds up its months, $0 before the first payment and none past this month`() throws {
        let collected = income([
            .init(paidAt: day("2023-06-10"), total: aud("700")),
            .init(paidAt: day("2023-11-10"), total: aud("300")),
        ])
        let past = try #require(collected.year(2023))
        #expect(past.months.count == 12)
        #expect(past.first.start == sydneyTime("2023-01-01T00:00"))
        #expect(past.first.total == aud("0"), "before the first payment: nothing")
        #expect(past.last.start == sydneyTime("2023-12-01T00:00"))
        #expect(past.total == aud("1000"))
        #expect(past.includesThisMonth == false)

        let soFar = try #require(income([.init(paidAt: day("2027-02-10"), total: aud("4900"))], today: "2027-03-15")
            .year(2027))
        #expect(soFar.months.count == 3, "January to March")
        #expect(soFar.total == aud("4900"))
        #expect(soFar.includesThisMonth)
    }

    @Test func `the last 12 months end with this one`() {
        let collected = income([.init(paidAt: day("2026-12-02"), total: aud("3150"))], today: "2027-03-15")
        let last = collected.lastTwelveMonths
        #expect(last.first.start == sydneyTime("2026-04-01T00:00"))
        #expect(last.last.start == sydneyTime("2027-03-01T00:00"))
        #expect(last.total == aud("3150"))
    }

    @Test func `a year past this month has no months to show`() {
        #expect(income([]).year(2027) == nil)
    }

    @Test func `where a month starts at 1 am (daylight saving begins at midnight), later months still add up`() throws {
        // Asunción, Paraguay: on 1 October 2023 the clocks went from midnight to 1 am, so October began at 1 am.
        var asuncion = Calendar(identifier: .gregorian)
        asuncion.timeZone = try #require(TimeZone(identifier: "America/Asuncion"))
        let noon = { (year: Int, month: Int, day: Int) in
            asuncion.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast
        }
        let collected = CollectedIncome(
            payments: [
                .init(paidAt: noon(2023, 10, 10), total: aud("100")),
                .init(paidAt: noon(2023, 11, 10), total: aud("200")),
                .init(paidAt: noon(2024, 1, 10), total: aud("400")),
            ],
            currency: .aud,
            today: noon(2024, 2, 15),
            calendar: asuncion,
        )
        #expect(collected.lastTwelveMonths.total == aud("700"))
        #expect(collected.year(2023)?.total == aud("300"))
        #expect(collected.year(2024)?.total == aud("400"))
    }
}
