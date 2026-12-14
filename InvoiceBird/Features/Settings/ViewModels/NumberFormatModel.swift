import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Number format (Settings › Invoices): the prefix and the next number, with the number the next invoice
/// will get. A number already used is skipped, as when making an invoice, so the preview says so.
@Observable
@MainActor
final class NumberFormatModel {
    enum FormatError: Error, Equatable {
        case notDigits
    }

    var prefix: String
    var nextNumber: String

    private let settings: BusinessProfile
    private let context: ModelContext

    init(settings: BusinessProfile, context: ModelContext) {
        self.settings = settings
        self.context = context
        prefix = settings.numberPrefix
        nextNumber = settings.nextInvoiceNumber
    }

    private var numbering: InvoiceNumbering? {
        InvoiceNumbering(prefix: prefix, nextNumber: nextNumber)
    }

    /// What the next invoice gets, e.g. "INV-0042"; the typed number while it isn't digits.
    var preview: String {
        Self.preview(prefix: prefix, nextNumber: nextNumber, in: context)
    }

    /// The number a new invoice would get: the next number, or past it if that's already used.
    static func preview(prefix: String, nextNumber: String, in context: ModelContext) -> String {
        guard let numbering = InvoiceNumbering(prefix: prefix, nextNumber: nextNumber) else {
            return prefix + nextNumber
        }
        var numbers = FetchDescriptor<Invoice>()
        numbers.propertiesToFetch = [\.number]
        let existing = (try? context.fetch(numbers).map(\.number)) ?? []
        return numbering.numberForNewInvoice(existing: existing)
    }

    /// Says why the preview skips ahead: "FD-1042 is already used, so the next invoice is FD-1043."
    var note: String? {
        guard numbering != nil else { return nil }
        let typed = prefix + nextNumber
        let next = preview
        return typed == next ? nil : String(localized: "\(typed) is already used, so the next invoice is \(next).")
    }

    /// Shown under the field: the next number must be digits.
    var error: String? {
        numbering == nil ? String(localized: "Use digits only, e.g. 0042.") : nil
    }

    func save() throws {
        guard numbering != nil else { throw FormatError.notDigits }
        settings.numberPrefix = prefix
        settings.nextInvoiceNumber = nextNumber
        try context.save()
    }
}
