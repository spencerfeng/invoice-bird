import Foundation
import InvoiceKit
import SwiftData

extension Invoice {
    enum ActionError: Error, Equatable {
        /// The invoice's status doesn't offer this action, e.g. voiding a draft.
        case notAllowed(InvoiceAction)
    }

    /// Marks the invoice sent on `date` and freezes what it was sent with: each line's tax parts, the client's
    /// details, the template and the colour, so later edits never change an invoice the client already has.
    @MainActor
    func markSent(at date: Date, settings: BusinessProfile, isPremium: Bool = Plan.isPremium) throws {
        try check(.markSent, at: date)
        sentAt = date
        freezeSentDetails(settings: settings, isPremium: isPremium)
    }

    /// Freezes what the client has: the template, the colour, the client's details and each line's tax, as they
    /// are now. Run on sending, and again when a sent invoice is edited (QuickBooks style), so the next PDF and
    /// email show the edited version.
    /// The template and colour frozen are the ones that print: on the free plan, Classic in the chosen colour,
    /// whatever template was picked, so a later upgrade never changes what the client already has.
    @MainActor
    func freezeSentDetails(settings: BusinessProfile, isPremium: Bool = Plan.isPremium) {
        let look = draftLook(settings: settings, isPremium: isPremium)
        sentWith = SentDetails(
            templateID: look.template.id,
            accentColor: look.accentColor,
            client: client.map(ClientSnapshot.init(of:)),
        )
        for line in items ?? [] {
            line.frozenTaxParts = line.taxRate?.parts
        }
    }

    /// Undoes Mark as sent: the invoice is a draft again and follows its rates, client, template and colour
    /// as they are now.
    func markNotSent() throws {
        try check(.markNotSent, at: .now)
        sentAt = nil
        sentWith = nil
        for line in items ?? [] {
            line.frozenTaxParts = nil
        }
    }

    /// Records that the money arrived on `date` (the user picks it).
    func markPaid(on date: Date) throws {
        try check(.markPaid, at: date)
        paidAt = date
    }

    /// Undoes Mark paid, e.g. after marking the wrong invoice.
    func markUnpaid() throws {
        try check(.markUnpaid, at: .now)
        paidAt = nil
    }

    /// Deletes a draft for good. Sent invoices can't be deleted, only voided, so the record is kept. Saved at
    /// once. Its number stays used (see ``makeNew(in:settings:today:calendar:)``).
    func delete(from context: ModelContext) throws {
        try check(.delete, at: .now)
        context.delete(self)
        try context.save()
    }

    /// Cancels a sent invoice but keeps it: it stays in the app with its number and leaves every total.
    func void(at date: Date) throws {
        try check(.void, at: date)
        voidedAt = date
    }

    /// Throws unless the invoice's status on `date` allows `action`. The calendar only decides Sent vs Overdue,
    /// which allow the same actions, so the device's own calendar is fine here.
    private func check(_ action: InvoiceAction, at date: Date) throws {
        guard status(today: date, calendar: .current).allows(action) else { throw ActionError.notAllowed(action) }
    }
}
