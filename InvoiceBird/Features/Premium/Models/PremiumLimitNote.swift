import Foundation
import InvoiceKit

/// Over the Premium screen when a new invoice or duplicate passes the free cap (board PremiumLimit): which month is
/// used up, when it resets, and that nothing was lost.
struct PremiumLimitNote: Equatable {
    /// "You've used your 2 free invoices for December."
    let title: String
    /// "Your free invoices reset on 1 January. Your drafts, sent invoices and clients are all still here."
    let detail: String

    init(today: Date, calendar: Calendar, locale: Locale = .current) {
        let month = today.formatted(Date.FormatStyle(locale: locale, calendar: calendar).month(.wide))
        let next = calendar.dateInterval(of: .month, for: today)?.end ?? today
        let reset = next.formatted(Date.FormatStyle(locale: locale, calendar: calendar).day().month(.wide))
        let limit = FreeInvoiceCount.invoicesPerMonth
        title = String(localized: "You've used your \(limit) free invoices for \(month).")
        detail = String(localized: """
        Your free invoices reset on \(reset). Your drafts, sent invoices and clients are all still here.
        """)
    }
}
