import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The invoice screen (board InvoiceDetail): summary, the buttons its status allows, the ⋯ menu and activity. Statuses
/// are worked out for `today` when shown.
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
    /// The PDF as it prints now: made on opening and redrawn before showing, sending or sharing, so no client or
    /// business change is missed. Nil if it can't be made.
    private(set) var pdf: RenderedPDF?
    /// Pixels per point, set by the screen before redrawing so the preview is sharp; 2 until then.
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
        // Drawn at the largest size shown (beside the summary on the Duo); smaller ones scale it down.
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

    /// The third button beside Share PDF and Duplicate, following the status; none when void.
    var mainStatusAction: InvoiceAction? {
        switch status {
        case .draft: .markSent
        case .sent, .overdue: .markPaid
        case .paid: .markUnpaid
        case .void: nil
        }
    }

    /// The ⋯ menu: mark sent and delete for a draft; mark not sent and void once sent; nothing once paid or void.
    var menuActions: [InvoiceAction] {
        switch status {
        case .draft: [.markSent, .delete]
        case .sent, .overdue: [.markNotSent, .void]
        case .paid, .void: []
        }
    }

    /// Drafts and sent invoices can be edited (sent stays sent); paid ones must be marked unpaid first; void never
    /// changes.
    var canEdit: Bool {
        status == .draft || status == .sent || status == .overdue
    }

    /// Live, so the free plan's note follows a purchase or refund. Tests fix it.
    private var isPremium: Bool {
        premiumOverride ?? Plan.isPremium
    }

    private let premiumOverride: Bool?

    /// Added to the delete and void confirmations on the free plan: this month's invoice still counts toward the 2. Nil
    /// on Premium.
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

    /// Does `action` (confirmed where needed) and saves. `date` is today for sending and voiding, the picked date for
    /// paid.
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
