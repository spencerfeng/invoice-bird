import Foundation
import InvoiceKit

/// The Invoices "Collected" card (board Invoices): what came in each month, from paid invoices only (an invoice
/// marked unpaid, or void, leaves the totals; archived clients' invoices still count), in the business's
/// currency. The headline adds up the 12 months showing.
struct CollectedCard {
    /// One bar: the month's short name, the year under January, its total for the chart (Swift Charts plots
    /// `Double`; the money itself stays `Decimal` in ``income``), and what VoiceOver says for it.
    struct Bar: Identifiable, Equatable {
        let start: Date
        let label: String
        let year: String?
        let amount: Double
        let isCurrent: Bool
        /// "December 2026".
        let spokenMonth: String
        /// "$3,150", or "Nothing collected".
        let spokenAmount: String

        var id: Date {
            start
        }
    }

    /// A month on the Collected screen: "December 2026", "$3,150" ("$0" for a month with nothing in).
    struct MonthRow: Identifiable, Equatable {
        let name: String
        let amount: String
        let isCurrent: Bool
        let hasPayments: Bool

        var id: String {
            name
        }
    }

    let bars: [Bar]
    private let income: CollectedIncome
    private let currency: Currency
    private let locale: Locale
    private let calendar: Calendar

    /// Nil only if no currency can be worked out: neither the business's nor any payment's.
    @MainActor
    init?(invoices: [Invoice], currencyCode: String, today: Date, calendar: Calendar, locale: Locale = .current) {
        self.locale = locale
        self.calendar = calendar
        let payments = invoices.compactMap { invoice -> CollectedIncome.Payment? in
            guard
                invoice.status(today: today, calendar: calendar) == .paid,
                let paidAt = invoice.paidAt,
                let total = try? invoice.totals().total
            else { return nil }
            return CollectedIncome.Payment(paidAt: paidAt, total: total)
        }
        guard let currency = Currency(code: currencyCode) ?? payments.first?.total.currency else { return nil }
        self.currency = currency
        income = CollectedIncome(payments: payments, currency: currency, today: today, calendar: calendar)
        let monthName = Date.FormatStyle(locale: locale, calendar: calendar).month(.abbreviated)
        let yearName = Date.FormatStyle(locale: locale, calendar: calendar).year(.defaultDigits)
        let spokenName = Date.FormatStyle(locale: locale, calendar: calendar).month(.wide).year(.defaultDigits)
        bars = income.months.map { month in
            let isJanuary = calendar.component(.month, from: month.start) == 1
            return Bar(
                start: month.start,
                label: month.start.formatted(monthName),
                year: isJanuary ? month.start.formatted(yearName) : nil,
                amount: NSDecimalNumber(decimal: month.total.amount).doubleValue,
                isCurrent: month.isCurrent,
                spokenMonth: month.start.formatted(spokenName),
                spokenAmount: month.total.amount == 0 ?
                    String(localized: "Nothing collected") : Self.whole(month.total, locale: locale),
            )
        }
    }

    var lastIndex: Int {
        bars.count - 1
    }

    /// How much of the timeline the chart shows: 365 days, so twelve whole months always fit (they span 365 or
    /// 366 days). A longer length (365.25 days) couldn't fit at the right end, so the chart stopped short of
    /// the newest window's 1st and the headline fell back a month.
    static let visibleLength: TimeInterval = 365 * 24 * 3600

    /// The last bar of the 12 showing when the chart's leading edge is at `scrollStart`: the window starts at the
    /// month nearest that edge, as the chart may stop a little either side of the 1st.
    func lastShown(scrolledTo scrollStart: Date) -> Int {
        let first = bars.indices.min { lhs, rhs in
            abs(bars[lhs].start.timeIntervalSince(scrollStart)) < abs(bars[rhs].start.timeIntervalSince(scrollStart))
        } ?? 0
        return min(lastIndex, first + CollectedIncome.visibleMonths - 1)
    }

    /// The first of the newest 12 months: where the chart starts, and where it moves on to once a new month
    /// starts (unless the user has scrolled back).
    var latestWindowStart: Date {
        income.window(endingWith: lastIndex).first.start
    }

    /// "$43,830": the 12 months ending with bar `index`, in whole units.
    func headline(endingWith index: Int) -> String {
        Self.whole(income.window(endingWith: index).total, locale: locale)
    }

    /// "Jan 2026 – Dec 2026 (so far)".
    func range(endingWith index: Int) -> String {
        let window = income.window(endingWith: index)
        let style = Date.FormatStyle(locale: locale, calendar: calendar).month(.abbreviated).year(.defaultDigits)
        let range = "\(window.first.start.formatted(style)) – \(window.last.start.formatted(style))"
        return window.includesThisMonth ? String(localized: "\(range) (so far)") : range
    }

    /// "$3,150": the corner's This month.
    var thisMonth: String {
        income.thisMonth.map { Self.whole($0, locale: locale) } ?? ""
    }

    /// Over the chart when the 12 months ending with bar `index` have nothing in: "No payments yet" until anything
    /// is paid in this currency, then "No payments in these months".
    func emptyNote(endingWith index: Int) -> String? {
        guard hasNoPayments(endingWith: index) else { return nil }
        return everPaid ? String(localized: "No payments in these months") : String(localized: "No payments yet")
    }

    /// Home's glance: the newest 12 bars, this month last.
    var newestBars: ArraySlice<Bar> {
        bars.suffix(CollectedIncome.visibleMonths)
    }

    /// Under the glance's headline: "Last 12 months", or why its bars are flat.
    var glanceCaption: String {
        guard hasNoPayments(endingWith: lastIndex) else { return String(localized: "Last 12 months") }
        return everPaid ? String(localized: "No payments in the last 12 months") : String(localized: "No payments yet")
    }

    /// The Collected screen's list: every month the chart has, newest first; none until anything is paid, as
    /// the chart already says "No payments yet".
    var months: [MonthRow] {
        guard everPaid else { return [] }
        let name = Date.FormatStyle(locale: locale, calendar: calendar).month(.wide).year(.defaultDigits)
        return income.months.reversed().map { month in
            MonthRow(
                name: month.start.formatted(name),
                amount: Self.whole(month.total, locale: locale),
                isCurrent: month.isCurrent,
                hasPayments: month.total.amount != 0,
            )
        }
    }

    private func hasNoPayments(endingWith index: Int) -> Bool {
        income.window(endingWith: index).months.allSatisfy { $0.total.amount == 0 }
    }

    /// Anything ever paid in this currency, or in another one the totals leave out.
    private var everPaid: Bool {
        income.months.contains { $0.total.amount != 0 } || income.leavesOutOtherCurrencies
    }

    /// Said under the chart when invoices in other currencies aren't in it.
    var otherCurrenciesNote: String? {
        guard income.leavesOutOtherCurrencies else { return nil }
        return String(localized: "In \(currency.code). Invoices in other currencies aren't included.")
    }

    private static func whole(_ money: Money, locale: Locale) -> String {
        money.amount.formatted(.currency(code: money.currency.code).precision(.fractionLength(0)).locale(locale))
    }
}
