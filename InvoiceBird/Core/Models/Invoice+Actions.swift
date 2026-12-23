import Foundation
import InvoiceKit
import SwiftData

extension Invoice {
    enum ActionError: Error, Equatable {
        /// The invoice's status doesn't offer this action, e.g. voiding a draft.
        case notAllowed(InvoiceAction)
    }

    /// Marks the invoice sent on `date` and freezes what it was sent with, so later edits never change it.
    @MainActor
    func markSent(at date: Date, settings: BusinessProfile, isPremium: Bool = Plan.isPremium) throws {
        try check(.markSent, at: date)
        sentAt = date
        for line in items ?? [] {
            line.frozenTaxParts = line.taxRate?.parts
        }
        freezeSentDetails(settings: settings, isPremium: isPremium)
    }

    /// Freezes the client, the template and colour. Runs on sending and when a sent invoice is edited (QuickBooks
    /// style), so the next PDF shows the edit; the editor sees to each line's tax. The look frozen is what prints
    /// (Classic on the free plan), so upgrading never changes a sent invoice.
    @MainActor
    func freezeSentDetails(settings: BusinessProfile, isPremium: Bool = Plan.isPremium) {
        let look = draftLook(settings: settings, isPremium: isPremium)
        sentWith = SentDetails(
            templateID: look.template.id,
            accentColor: look.accentColor,
            client: client.map(ClientSnapshot.init(of:)),
        )
    }

    /// Back to a draft, which follows its rates, client, template and colour as they are now.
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

    /// Undoes Mark Paid, e.g. after marking the wrong invoice.
    func markUnpaid() throws {
        try check(.markUnpaid, at: .now)
        paidAt = nil
    }

    /// Deletes a draft and saves. Sent invoices can only be voided. Its number stays used
    /// (``makeNew(in:settings:today:calendar:)``).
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

    /// Throws unless the status on `date` allows `action`. The calendar only splits Sent from Overdue, which allow the
    /// same actions, so the device's is fine.
    private func check(_ action: InvoiceAction, at date: Date) throws {
        guard status(today: date, calendar: .current).allows(action) else { throw ActionError.notAllowed(action) }
    }
}
