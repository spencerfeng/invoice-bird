import Foundation
import InvoiceKit

/// The Invoices list (board Invoices): the rows for the chosen chip and search, newest first, and the tiles
/// above them. Statuses are worked out for `today` when shown, with no background job.
struct InvoiceList {
    struct Row: Identifiable {
        let invoice: Invoice
        let number: String
        let clientName: String
        let status: InvoiceStatus
        /// "INV-0042 · Sent · due 21 Dec", "INV-0041 · Overdue 9 days", "INV-0043 · Draft · edited today".
        let caption: String
        let amount: String

        var id: Invoice.ID {
            invoice.id
        }
    }

    /// Outstanding, Overdue and Drafts, as text.
    struct Tiles: Equatable {
        let outstanding: String
        let overdue: String
        /// Drawn in the Overdue colour when true.
        let hasOverdue: Bool
        let drafts: String
    }

    let rows: [Row]
    private let summary: InvoiceSummary
    private let locale: Locale

    @MainActor
    init(
        invoices: [Invoice],
        filter: InvoiceFilter,
        search: String,
        today: Date,
        calendar: Calendar,
        locale: Locale = .current,
    ) {
        self.locale = locale
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        let dated = invoices.map { ($0, $0.status(today: today, calendar: calendar)) }
        summary = InvoiceSummary(dated.compactMap { invoice, status in
            (try? invoice.totals().total).map { InvoiceAmount(status: status, total: $0) }
        })
        rows = dated
            .filter { invoice, status in
                filter.includes(status) && (query.isEmpty || Self.matches(invoice, query))
            }
            .sorted { lhs, rhs in
                lhs.0.issueDate == rhs.0.issueDate ?
                    lhs.0.number.localizedStandardCompare(rhs.0.number) == .orderedDescending :
                    lhs.0.issueDate > rhs.0.issueDate
            }
            .map { invoice, status in
                Row(
                    invoice: invoice,
                    number: invoice.number,
                    clientName: invoice.client?.name ?? String(localized: "No client"),
                    status: status,
                    caption: Self.caption(invoice, status, today: today, calendar: calendar, locale: locale),
                    amount: (try? invoice.totals().total.text(locale: locale)) ?? "",
                )
            }
    }

    func tiles(yourCurrency: Currency?) -> Tiles {
        Tiles(
            outstanding: wholeAmounts(summary.outstanding, yourCurrency: yourCurrency),
            overdue: wholeAmounts(summary.overdue, yourCurrency: yourCurrency),
            hasOverdue: !summary.overdue.isEmpty,
            drafts: summary.drafts.formatted(.number.locale(locale)),
        )
    }

    /// "$8,450", or "$8,450 + EUR 300" for several currencies with your own first; zero in yours when there's none.
    private func wholeAmounts(_ amounts: [Money], yourCurrency: Currency?) -> String {
        let shown = amounts.isEmpty ?
            [yourCurrency].compactMap { $0.map(Money.zero) } :
            amounts.filter { $0.currency == yourCurrency } + amounts.filter { $0.currency != yourCurrency }
        return shown
            .map { $0.amount.formatted(.currency(code: $0.currency.code).precision(.fractionLength(0)).locale(locale)) }
            .joined(separator: " + ")
    }

    @MainActor
    private static func matches(_ invoice: Invoice, _ query: String) -> Bool {
        [invoice.number, invoice.client?.name].compactMap(\.self).contains {
            $0.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    @MainActor
    private static func caption(
        _ invoice: Invoice,
        _ status: InvoiceStatus,
        today: Date,
        calendar: Calendar,
        locale: Locale,
    ) -> String {
        let shortDate = Date.FormatStyle(date: .omitted, time: .omitted, locale: locale, calendar: calendar)
            .day().month(.abbreviated)
        let detail = switch status {
        case .draft:
            if calendar.isDate(invoice.updatedAt, inSameDayAs: today) {
                String(localized: "Draft · edited today")
            } else if
                let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
                calendar.isDate(invoice.updatedAt, inSameDayAs: yesterday)
            {
                String(localized: "Draft · edited yesterday")
            } else {
                String(localized: "Draft · edited \(invoice.updatedAt.formatted(shortDate))")
            }
        case .sent:
            String(localized: "Sent · due \(invoice.dueDate.formatted(shortDate))")
        case .overdue:
            String(localized: "Overdue \(overdueDays(invoice, today: today, calendar: calendar)) days")
        case .paid:
            String(localized: "Paid \((invoice.paidAt ?? today).formatted(shortDate))")
        case .void:
            String(localized: "Void")
        }
        return String(localized: "\(invoice.number) · \(detail)")
    }

    @MainActor
    private static func overdueDays(_ invoice: Invoice, today: Date, calendar: Calendar) -> Int {
        PaymentTerms.daysOverdue(due: invoice.dueDate, today: today, calendar: calendar)
    }
}
