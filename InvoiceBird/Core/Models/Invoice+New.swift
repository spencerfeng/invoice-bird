import Foundation
import InvoiceKit
import SwiftData

extension Invoice {
    enum NewInvoiceError: Error, Equatable {
        /// The stored next number isn't digits, so no number can be made.
        case invalidNextNumber(String)
    }

    /// Creates and inserts a new draft from Settings: its currency, Amounts are (No tax when not registered),
    /// a due date from the payment terms, and the next number. The number is the stored next number, or one
    /// past the highest existing number with the same prefix if that's higher; the stored number then moves
    /// past it, so deleting or voiding an invoice never frees its number.
    static func makeNew(
        in context: ModelContext,
        settings: BusinessProfile,
        today: Date,
        calendar: Calendar = .current,
    ) throws -> Invoice {
        guard let numbering = InvoiceNumbering(prefix: settings.numberPrefix, nextNumber: settings.nextInvoiceNumber)
        else {
            throw NewInvoiceError.invalidNextNumber(settings.nextInvoiceNumber)
        }
        var allNumbers = FetchDescriptor<Invoice>()
        allNumbers.propertiesToFetch = [\.number]
        let existing = try context.fetch(allNumbers).map(\.number)
        let number = numbering.numberForNewInvoice(existing: existing)
        settings.nextInvoiceNumber = numbering.advanced(past: number).nextNumber

        let dueDate = calendar.date(byAdding: .day, value: settings.defaultTermsDays, to: today) ?? today
        let invoice = Invoice(number: number, currencyCode: settings.currencyCode, issueDate: today, dueDate: dueDate)
        invoice.amountsAre = settings.notRegistered ? .noTax : settings.defaultAmountsAre
        invoice.createdAt = today
        invoice.updatedAt = today
        context.insert(invoice)
        // Saved at once: the moved counter is what stops a number being handed out twice.
        try context.save()
        return invoice
    }

    /// Changes the number by hand. If the new number is past the stored next number, the stored number moves
    /// past it too, so the number stays used even if this invoice is later deleted.
    func renumber(to newNumber: String, settings: BusinessProfile) {
        number = newNumber
        if let numbering = InvoiceNumbering(prefix: settings.numberPrefix, nextNumber: settings.nextInvoiceNumber) {
            settings.nextInvoiceNumber = numbering.advanced(past: newNumber).nextNumber
        }
    }
}
