import Foundation

/// The Invoices "Collected" card (DESIGN.md › Invoices; board Invoices): money in, by the calendar month it was
/// paid in, in the user's time zone. In one currency only (totals never mix currencies); payments in others are
/// left out and said to be. At least 24 months, ending with this month, so the chart can scroll back a year.
public struct CollectedIncome: Hashable, Sendable {
    /// A paid invoice: when it was paid and its total.
    public struct Payment: Hashable, Sendable {
        public let paidAt: Date
        public let total: Money

        public init(paidAt: Date, total: Money) {
            self.paidAt = paidAt
            self.total = total
        }
    }

    /// One bar: a month's first moment in the user's time zone, and what was collected in it.
    public struct Month: Hashable, Sendable, Identifiable {
        public let start: Date
        public let total: Money
        /// This month, still under way: faded and labelled on the chart.
        public let isCurrent: Bool

        public var id: Date {
            start
        }
    }

    public static let minimumMonths = 24

    /// Oldest first, ending with this month.
    public let months: [Month]
    /// Some payments were in another currency and aren't in these totals.
    public let leavesOutOtherCurrencies: Bool

    public init(payments: [Payment], currency: Currency, today: Date, calendar: Calendar) {
        let monthStart = { (date: Date) in calendar.dateInterval(of: .month, for: date)?.start ?? date }
        let thisMonth = monthStart(today)
        let counted = payments.filter { $0.total.currency == currency }
        leavesOutOtherCurrencies = payments.contains { $0.total.currency != currency }

        let byMonth = Dictionary(grouping: counted) { monthStart($0.paidAt) }
        let earliestPaid = byMonth.keys.min() ?? thisMonth
        let earliestShown = calendar
            .date(byAdding: .month, value: -(Self.minimumMonths - 1), to: thisMonth) ?? thisMonth
        var start = min(earliestPaid, earliestShown)
        var months: [Month] = []
        while start <= thisMonth {
            let total = (byMonth[start] ?? []).map(\.total).sum(in: currency)
            months.append(Month(start: start, total: total, isCurrent: start == thisMonth))
            guard let next = calendar.date(byAdding: .month, value: 1, to: start) else { break }
            start = next
        }
        self.months = months
    }

    /// The 12 months the chart shows at once.
    public static let visibleMonths = 12

    /// Twelve months showing: the headline adds them up.
    public struct Window: Hashable, Sendable {
        public let months: [Month]
        public let total: Money

        public var first: Month {
            months[0]
        }

        public var last: Month {
            months[months.count - 1]
        }

        /// The headline's range then says "(so far)".
        public var includesThisMonth: Bool {
            months.contains(where: \.isCurrent)
        }
    }

    /// The 12 months ending with `months[index]`, never past the oldest month.
    public func window(endingWith index: Int) -> Window {
        let end = min(max(index, Self.visibleMonths - 1), months.count - 1)
        let shown = Array(months[max(0, end - Self.visibleMonths + 1) ... end])
        let currency = shown[0].total.currency
        return Window(months: shown, total: shown.map(\.total).sum(in: currency))
    }

    /// Collected so far this month: the card's corner.
    public var thisMonth: Money? {
        months.last?.total
    }
}
