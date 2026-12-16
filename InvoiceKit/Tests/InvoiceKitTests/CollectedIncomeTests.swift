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
}
