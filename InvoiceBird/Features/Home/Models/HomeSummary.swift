import Foundation
import InvoiceKit

/// Home's tiles (decided with Spencer, 2026-12-20): Outstanding and Overdue with how many invoices make them up, and
/// Drafts, over all time. Each opens Invoices on its chip. Statuses are worked out for `today` when shown, with no
/// background job.
struct HomeSummary: Equatable {
    /// "Outstanding", "$3,780" over "2 invoices", opening Unpaid.
    struct Tile: Equatable {
        let title: String
        let amount: String
        let caption: String
        let chip: InvoiceFilter
        /// Drawn in the Overdue colour: Overdue while anything is overdue.
        var isAlert = false
    }

    let outstanding: Tile
    let overdue: Tile
    let drafts: Tile

    /// In the order Home shows them.
    var tiles: [Tile] {
        [outstanding, overdue, drafts]
    }

    @MainActor
    init(invoices: [Invoice], yourCurrency: Currency?, today: Date, calendar: Calendar, locale: Locale = .current) {
        let summary = InvoiceSummary(invoices.compactMap { invoice in
            (try? invoice.totals().total).map {
                InvoiceAmount(status: invoice.status(today: today, calendar: calendar), total: $0)
            }
        })
        func amounts(_ money: [Money]) -> String {
            Self.wholeAmounts(money, yourCurrency: yourCurrency, locale: locale)
        }
        outstanding = Tile(
            title: String(localized: "Outstanding"),
            amount: amounts(summary.outstanding),
            caption: String(localized: "\(summary.outstandingCount) invoices"),
            chip: .unpaid,
        )
        overdue = Tile(
            title: String(localized: "Overdue"),
            amount: amounts(summary.overdue),
            caption: String(localized: "\(summary.overdueCount) invoices"),
            chip: .overdue,
            isAlert: !summary.overdue.isEmpty,
        )
        drafts = Tile(
            title: String(localized: "Drafts"),
            amount: summary.drafts.formatted(.number.locale(locale)),
            caption: String(localized: "not sent"),
            chip: .draft,
        )
    }

    /// "$8,450", or "$8,450 + EUR 300" for several currencies with your own first; zero in yours when there's none.
    private static func wholeAmounts(_ amounts: [Money], yourCurrency: Currency?, locale: Locale) -> String {
        let shown = amounts.isEmpty ?
            [yourCurrency].compactMap { $0.map(Money.zero) } :
            amounts.filter { $0.currency == yourCurrency } + amounts.filter { $0.currency != yourCurrency }
        return shown
            .map { $0.amount.formatted(.currency(code: $0.currency.code).precision(.fractionLength(0)).locale(locale)) }
            .joined(separator: " + ")
    }
}
