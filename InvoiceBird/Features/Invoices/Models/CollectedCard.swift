import Foundation
import InvoiceKit

/// What came in each month (board Invoices), from paid invoices only (an invoice marked unpaid, or void, leaves the
/// totals; archived clients' invoices still count), in the business's currency. Home's glance shows the last 12
/// months; the Collected screen shows the last 12 months or a calendar year, picked from ``periods`` (decided with
/// Spencer, 2026-12-18).
struct CollectedCard {
    /// What the Collected screen shows.
    enum Period: Hashable {
        case lastTwelveMonths
        case year(Int)
    }

    /// One bar: the month's short name, the year under January, its total for the chart (Swift Charts plots
    /// `Double`; the money itself stays `Decimal` in ``income``), and what VoiceOver says for it. In this year, the
    /// months still to come are slots (`isAhead`), drawn fainter than a month with nothing in.
    struct Bar: Identifiable, Equatable {
        let start: Date
        let label: String
        let year: String?
        let amount: Double
        let isCurrent: Bool
        var isAhead = false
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

    private let income: CollectedIncome
    private let currency: Currency
    private let locale: Locale
    private let calendar: Calendar
    /// Dates in the user's locale and calendar; each use picks its fields.
    private let dates: Date.FormatStyle

    /// Nil only if no currency can be worked out: neither the business's nor any payment's.
    @MainActor
    init?(invoices: [Invoice], currencyCode: String, today: Date, calendar: Calendar, locale: Locale = .current) {
        self.locale = locale
        self.calendar = calendar
        dates = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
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
    }

    /// The menu's choices: the last 12 months, then each year, newest first, back to the first payment's.
    var periods: [Period] {
        [.lastTwelveMonths] + income.years.map(Period.year)
    }

    /// The period to show: `period`, or the last 12 months once it's no longer offered (its only payment marked
    /// unpaid, or the clock gone back into an earlier year).
    func available(_ period: Period) -> Period {
        periods.contains(period) ? period : .lastTwelveMonths
    }

    /// "Last 12 months", "2026".
    func name(of period: Period) -> String {
        switch period {
        case .lastTwelveMonths: String(localized: "Last 12 months")
        case let .year(year): String(year)
        }
    }

    /// Twelve bars: the last 12 months, or January to December, the months still to come as slots.
    func bars(for period: Period) -> [Bar] {
        let shown = window(for: period).months.map(bar)
        guard case let .year(year) = period, shown.count < 12 else { return shown }
        let ahead = (shown.count + 1 ... 12).compactMap { month -> Bar? in
            guard let start = calendar.date(from: DateComponents(year: year, month: month, day: 1)) else { return nil }
            return Bar(
                start: start,
                label: start.formatted(dates.month(.abbreviated)),
                year: nil,
                amount: 0,
                isCurrent: false,
                isAhead: true,
                spokenMonth: "",
                spokenAmount: "",
            )
        }
        return shown + ahead
    }

    /// "$43,830": the period's total, in whole units.
    func headline(for period: Period) -> String {
        Self.whole(window(for: period).total, locale: locale)
    }

    /// "Jan 2026 – Dec 2026 (so far)" for the last 12 months; "Jan – Mar 2027 (so far)", "Jan 2027 (so far)" or
    /// "Jan – Dec 2026" for a year. The locale's own range format.
    func range(for period: Period) -> String {
        let window = window(for: period)
        let style = Date.IntervalFormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .month(.abbreviated)
            .year()
        let range = (window.first.start ..< window.last.start).formatted(style)
        return window.includesThisMonth ? String(localized: "\(range) (so far)") : range
    }

    /// The corner's This month, while the period includes it.
    func showsThisMonth(for period: Period) -> Bool {
        window(for: period).includesThisMonth
    }

    /// "$3,150": the corner's This month.
    var thisMonth: String {
        income.thisMonth.map { Self.whole($0, locale: locale) } ?? ""
    }

    /// Over the chart when the period has nothing in: "No payments yet" until anything is paid in this currency,
    /// then "No payments in these months".
    func emptyNote(for period: Period) -> String? {
        guard hasNoPayments(window(for: period)) else { return nil }
        return everPaid ? String(localized: "No payments in these months") : String(localized: "No payments yet")
    }

    /// Under the glance's headline: "Last 12 months", or why its bars are flat.
    var glanceCaption: String {
        guard hasNoPayments(income.lastTwelveMonths) else { return String(localized: "Last 12 months") }
        return everPaid ? String(localized: "No payments in the last 12 months") : String(localized: "No payments yet")
    }

    /// By month: the period's months to date, newest first; none until anything is paid in this currency, as the
    /// chart already says why it's flat.
    func months(for period: Period) -> [MonthRow] {
        guard income.months.contains(where: { $0.total.amount != 0 }) else { return [] }
        return window(for: period).months.reversed().map { month in
            MonthRow(
                name: month.start.formatted(dates.month(.wide).year(.defaultDigits)),
                amount: Self.whole(month.total, locale: locale),
                isCurrent: month.isCurrent,
                hasPayments: month.total.amount != 0,
            )
        }
    }

    /// Said under the chart when invoices in other currencies aren't in it.
    var otherCurrenciesNote: String? {
        guard income.leavesOutOtherCurrencies else { return nil }
        return String(localized: "In \(currency.code). Invoices in other currencies aren't included.")
    }

    private func window(for period: Period) -> CollectedIncome.Window {
        switch period {
        case .lastTwelveMonths: income.lastTwelveMonths
        case let .year(year): income.year(year) ?? income.lastTwelveMonths
        }
    }

    private func bar(_ month: CollectedIncome.Month) -> Bar {
        let style = dates
        let isJanuary = calendar.component(.month, from: month.start) == 1
        return Bar(
            start: month.start,
            label: month.start.formatted(style.month(.abbreviated)),
            year: isJanuary ? month.start.formatted(style.year(.defaultDigits)) : nil,
            amount: NSDecimalNumber(decimal: month.total.amount).doubleValue,
            isCurrent: month.isCurrent,
            spokenMonth: month.start.formatted(style.month(.wide).year(.defaultDigits)),
            spokenAmount: month.total.amount == 0 ?
                String(localized: "Nothing collected") : Self.whole(month.total, locale: locale),
        )
    }

    private func hasNoPayments(_ window: CollectedIncome.Window) -> Bool {
        window.months.allSatisfy { $0.total.amount == 0 }
    }

    /// Anything ever paid in this currency, or in another one the totals leave out.
    private var everPaid: Bool {
        income.months.contains { $0.total.amount != 0 } || income.leavesOutOtherCurrencies
    }

    private static func whole(_ money: Money, locale: Locale) -> String {
        money.amount.formatted(.currency(code: money.currency.code).precision(.fractionLength(0)).locale(locale))
    }
}
