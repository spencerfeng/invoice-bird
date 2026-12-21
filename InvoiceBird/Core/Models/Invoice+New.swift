import Foundation
import InvoiceKit
import SwiftData

extension Invoice {
    enum NewInvoiceError: Error, Equatable {
        /// The stored next number isn't digits, so no number can be made.
        case invalidNextNumber(String)
    }

    /// Inserts a new draft from Settings' currency, tax treatment (no tax when not registered), payment terms and next
    /// number. The number is the stored one or one past the highest with the same prefix, whichever is higher, and the
    /// stored number moves past it, so deleting or voiding never frees a number.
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

    /// Renumbers by hand. A number past the stored next number moves it on too, so it stays used if this invoice is
    /// deleted.
    func renumber(to newNumber: String, settings: BusinessProfile) {
        number = newNumber
        if let numbering = InvoiceNumbering(prefix: settings.numberPrefix, nextNumber: settings.nextInvoiceNumber) {
            settings.nextInvoiceNumber = numbering.advanced(past: newNumber).nextNumber
        }
    }
}
