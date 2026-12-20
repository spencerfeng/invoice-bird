import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The invoice's own screen (board InvoiceDetail): its summary, the buttons its status allows, the ⋯ menu,
/// and its activity. Statuses are worked out for `today` when shown.
@Observable
@MainActor
final class InvoiceDetailModel {
    let invoice: Invoice
    private let settings: BusinessProfile
    private let context: ModelContext
    /// The clock, read each time: an open screen turns Sent into Overdue after the due date.
    private let now: () -> Date
    private let calendar: Calendar
    private let locale: Locale
    /// The invoice's PDF as it prints now: made on opening and redrawn before it's shown, sent or shared, so a
    /// change to the client or the business is never missed. Nil if it can't be made.
    private(set) var pdf: RenderedPDF?
    /// The screen's pixels to the point, set by the screen before it redraws, so the preview page is sharp; 2 until
    /// then.
    var previewScale: CGFloat = 2

    init(
        invoice: Invoice,
        settings: BusinessProfile,
        context: ModelContext,
        calendar: Calendar = .current,
        locale: Locale = .current,
        isPremium: Bool? = nil,
        now: @escaping () -> Date = { .now },
    ) {
        premiumOverride = isPremium
        self.invoice = invoice
        self.settings = settings
        self.context = context
        self.now = now
        self.calendar = calendar
        self.locale = locale
        redrawPDF()
    }

    func redrawPDF() {
        // Drawn at the largest size it's shown, the page beside the summary on the iPhone Duo's inner screen; a
        // smaller one scales it down.
        pdf = RenderedPDF(
            invoice: invoice,
            settings: settings,
            calendar: calendar,
            locale: locale,
            previewWidth: InvoiceDetailLayout.widePageWidth,
            previewScale: previewScale,
        )
    }

    /// "Tap to preview the full PDF · A4 · 1 page".
    var previewCaption: String {
        let count = String(localized: "\(pdf?.pageCount ?? 1) pages")
        return String(localized: "Tap to preview the full PDF · \(settings.paperSize.title) · \(count)")
    }

    private var today: Date {
        now()
    }

    var status: InvoiceStatus {
        invoice.status(today: today, calendar: calendar)
    }

    /// "INV-0042 · Northwind Studio".
    var heading: String {
        guard let client = invoice.client?.name else { return invoice.number }
        return String(localized: "\(invoice.number) · \(client)")
    }

    var total: String {
        (try? invoice.totals().total.text(locale: locale)) ?? ""
    }

    /// "Due 21 Dec 2026 · Net 14".
    var dueLine: String {
        let date = invoice.dueDate.formatted(Date.FormatStyle(
            date: .abbreviated,
            time: .omitted,
            locale: locale,
            calendar: calendar,
        ))
        let terms = PaymentTerms.days(issued: invoice.issueDate, due: invoice.dueDate, calendar: calendar)
        return String(localized: "Due \(date) · Net \(terms)")
    }

    /// The third button beside Share PDF and Duplicate: Mark as sent on a draft, Mark paid once sent, Mark
    /// unpaid once paid, and none on a void invoice.
    var mainStatusAction: InvoiceAction? {
        switch status {
        case .draft: .markSent
        case .sent, .overdue: .markPaid
        case .paid: .markUnpaid
        case .void: nil
        }
    }

    /// The ⋯ menu: Mark as sent and Delete for a draft; Mark as not sent and Void for a sent one; nothing once
    /// paid (Mark unpaid first) or void.
    var menuActions: [InvoiceAction] {
        switch status {
        case .draft: [.markSent, .delete]
        case .sent, .overdue: [.markNotSent, .void]
        case .paid, .void: []
        }
    }

    /// Drafts and sent invoices can be edited (a sent one stays sent); paid ones need Mark unpaid first, and
    /// void ones never change.
    var canEdit: Bool {
        status == .draft || status == .sent || status == .overdue
    }

    /// Live, so the free plan's note follows a purchase or refund. Tests fix it.
    private var isPremium: Bool {
        premiumOverride ?? Plan.isPremium
    }

    private let premiumOverride: Bool?

    /// Added to the Delete and Void confirmations on the free plan: an invoice made this month still counts toward
    /// its 2 free invoices. Premium has no count, so nothing.
    var freePlanNote: String? {
        guard !isPremium, calendar.isDate(invoice.createdAt, equalTo: today, toGranularity: .month) else { return nil }
        return String(
            localized: "It will still count as 1 of your \(FreeInvoiceCount.invoicesPerMonth) free invoices this month."
        )
    }

    // MARK: Activity

    /// One line of Activity: what happened and when.
    struct Event: Equatable {
        let label: String
        let when: String
    }

    /// Created, Sent, Edited (changed after it was sent), Paid and Voided, in that order.
    var activity: [Event] {
        var events = [Event(label: String(localized: "Created"), when: moment(invoice.createdAt))]
        if let sentAt = invoice.sentAt {
            events.append(Event(label: String(localized: "Sent"), when: moment(sentAt)))
            if invoice.updatedAt > sentAt {
                events.append(Event(label: String(localized: "Edited"), when: moment(invoice.updatedAt)))
            }
        }
        if let paidAt = invoice.paidAt {
            events.append(Event(label: String(localized: "Paid"), when: day(paidAt)))
        }
        if let voidedAt = invoice.voidedAt {
            events.append(Event(label: String(localized: "Voided"), when: moment(voidedAt)))
        }
        return events
    }

    /// "Today, 9:41", or "7 Dec 2026, 9:41".
    private func moment(_ date: Date) -> String {
        let time = date.formatted(Date.FormatStyle(
            date: .omitted,
            time: .shortened,
            locale: locale,
            calendar: calendar,
        ))
        guard !calendar.isDate(date, inSameDayAs: today) else { return String(localized: "Today, \(time)") }
        return "\(day(date)), \(time)"
    }

    /// "28 Nov 2026": the day paid is a date the user picked, with no time.
    private func day(_ date: Date) -> String {
        date.formatted(Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, calendar: calendar))
    }

    // MARK: Actions

    /// Does `action` (already confirmed where it needs to be) and saves. `date` is when it happened: today for
    /// Mark as sent and Void, the date picked for Mark paid.
    func perform(_ action: InvoiceAction, at date: Date) throws {
        switch action {
        case .markSent: try invoice.markSent(at: date, settings: settings)
        case .markNotSent: try invoice.markNotSent()
        case .markPaid: try invoice.markPaid(on: date)
        case .markUnpaid: try invoice.markUnpaid()
        case .void: try invoice.void(at: date)
        case .delete:
            try invoice.delete(from: context)
            return
        }
        try context.save()
    }
}
