import Foundation

/// The Invoices "Collected" card (DESIGN.md › Invoices; board Invoices): money in, by the calendar month it was
/// paid in, in the user's time zone. In one currency only (totals never mix currencies); payments in others are
/// left out and said to be. At least 24 months, ending with this month, back to the first payment. The Collected
/// screen shows the last 12 months or a calendar year (``years``, ``year(_:)``).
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
    /// The years to pick, newest first: this year back to the first payment's.
    public let years: [Int]
    private let currency: Currency
    private let calendar: Calendar

    public init(payments: [Payment], currency: Currency, today: Date, calendar: Calendar) {
        let monthStart = { (date: Date) in Self.monthStart(of: date, in: calendar) }
        let thisMonth = monthStart(today)
        let counted = payments.filter { $0.total.currency == currency }
        leavesOutOtherCurrencies = payments.contains { $0.total.currency != currency }

        let byMonth = Dictionary(grouping: counted) { monthStart($0.paidAt) }
        let earliestPaid = byMonth.keys.min() ?? thisMonth
        self.calendar = calendar
        self.currency = currency
        let thisYear = calendar.component(.year, from: thisMonth)
        years = Array((calendar.component(.year, from: earliestPaid) ... thisYear).reversed())
        let earliestShown = calendar
            .date(byAdding: .month, value: -(Self.minimumMonths - 1), to: thisMonth) ?? thisMonth
        var start = min(earliestPaid, earliestShown)
        var months: [Month] = []
        while start <= thisMonth {
            let total = (byMonth[start] ?? []).map(\.total).sum(in: currency)
            months.append(Month(start: start, total: total, isCurrent: start == thisMonth))
            // Snapped to the month's start: where a month starts at 1 am (daylight saving beginning at midnight),
            // adding a month to it would land an hour late from then on and miss every later month's payments.
            guard let next = calendar.date(byAdding: .month, value: 1, to: start) else { break }
            start = monthStart(next)
        }
        self.months = months
    }

    /// The last 12 months' length.
    public static let visibleMonths = 12

    /// A period's months, 1 to 12, and their total.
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
    func window(endingWith index: Int) -> Window {
        let end = min(max(index, Self.visibleMonths - 1), months.count - 1)
        let shown = Array(months[max(0, end - Self.visibleMonths + 1) ... end])
        let currency = shown[0].total.currency
        return Window(months: shown, total: shown.map(\.total).sum(in: currency))
    }

    /// The 12 months ending with this one: home's glance, and the Collected screen's first choice.
    public var lastTwelveMonths: Window {
        window(endingWith: months.count - 1)
    }

    /// A calendar year's months, January on: $0 before the first payment, and none past this month. Nil for a
    /// year that hasn't started.
    public func year(_ year: Int) -> Window? {
        let thisMonth = months[months.count - 1].start
        let shown = (1 ... 12).compactMap { month -> Month? in
            guard
                let day = calendar.date(from: DateComponents(year: year, month: month, day: 15)),
                case let start = Self.monthStart(of: day, in: calendar),
                start <= thisMonth
            else { return nil }
            return months.first { calendar.isDate($0.start, equalTo: start, toGranularity: .month) } ??
                Month(start: start, total: Money(0, currency: currency), isCurrent: false)
        }
        guard !shown.isEmpty else { return nil }
        return Window(months: shown, total: shown.map(\.total).sum(in: currency))
    }

    private static func monthStart(of date: Date, in calendar: Calendar) -> Date {
        calendar.dateInterval(of: .month, for: date)?.start ?? date
    }

    /// Collected so far this month: the card's corner.
    public var thisMonth: Money? {
        months.last?.total
    }
}
