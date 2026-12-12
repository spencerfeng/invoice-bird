import Foundation

/// Where an invoice stands, worked out from its dates each time it's shown. Never stored.
public enum InvoiceStatus: Hashable, Sendable {
    case draft
    case sent
    /// Sent, and the due date has passed. The due date itself is the last day to pay, so an invoice
    /// due 21 Dec turns overdue on 22 Dec in the calendar's time zone.
    case overdue
    case paid
    /// Cancelled after sending: kept as a record, counted as owed nowhere. Checked before everything else.
    case void

    public init(sentAt: Date?, paidAt: Date?, voidedAt: Date?, dueDate: Date?, today: Date, calendar: Calendar) {
        if voidedAt != nil {
            self = .void
        } else if paidAt != nil {
            self = .paid
        } else if sentAt == nil {
            self = .draft
        } else if let dueDate, calendar.startOfDay(for: today) > calendar.startOfDay(for: dueDate) {
            self = .overdue
        } else {
            self = .sent
        }
    }
}

/// Something the user can do to an invoice from its detail screen.
public enum InvoiceAction: Hashable, Sendable, CaseIterable {
    case markSent, markNotSent, markPaid, markUnpaid, delete, void
}

public extension InvoiceStatus {
    /// Drafts can be sent or deleted, not paid: Mark paid comes after sending, so a paid invoice is always one
    /// whose details were frozen. Sent invoices can only be voided, so the record is kept; paid invoices must
    /// be marked unpaid before anything else; a void invoice is final.
    func allows(_ action: InvoiceAction) -> Bool {
        switch self {
        case .draft: [.markSent, .delete].contains(action)
        case .sent, .overdue: [.markNotSent, .markPaid, .void].contains(action)
        case .paid: action == .markUnpaid
        case .void: false
        }
    }
}
