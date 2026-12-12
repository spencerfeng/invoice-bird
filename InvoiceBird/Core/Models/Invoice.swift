import Foundation
import InvoiceKit
import SwiftData

extension SchemaV1 {
    @Model
    final class Invoice {
        /// Stable across devices and reinstalls, unlike the store's own identifier, so it can be kept outside the
        /// store (the free plan's count of this month's invoices lives in iCloud key-value storage). Not unique-
        /// constrained, which CloudKit doesn't allow.
        var id: UUID = UUID() // swiftlint:disable:this redundant_type_annotation
        var number: String = ""
        /// ISO code the invoice was made in. It keeps it even if Settings' currency changes later.
        var currencyCode: String = ""
        var issueDate: Date = Date.now // swiftlint:disable:this redundant_type_annotation
        var dueDate: Date = Date.now // swiftlint:disable:this redundant_type_annotation
        var amountsAre: AmountsAre = AmountsAre.exclusive // swiftlint:disable:this redundant_type_annotation
        var client: Client?
        /// This invoice's own template, chosen in the editor. Nil follows Settings.
        var templateID: String?
        /// Set when sent: the template, colour and client details the invoice went out with. Nil on a draft.
        var sentWith: SentDetails?
        var notes: String = ""
        @Relationship(deleteRule: .cascade, inverse: \LineItem.invoice)
        var items: [LineItem]? = []
        var sentAt: Date?
        var paidAt: Date?
        var voidedAt: Date?
        var createdAt: Date = Date.now // swiftlint:disable:this redundant_type_annotation
        /// When the invoice was last edited, for "edited today" on drafts in the list.
        var updatedAt: Date = Date.now // swiftlint:disable:this redundant_type_annotation

        init(number: String, currencyCode: String, issueDate: Date, dueDate: Date) {
            self.number = number
            self.currencyCode = currencyCode
            self.issueDate = issueDate
            self.dueDate = dueDate
        }

        /// The lines in the order the user arranged them.
        var sortedItems: [LineItem] {
            (items ?? []).sorted { $0.sortIndex < $1.sortIndex }
        }

        /// Adds `line` at the end. On a sent invoice its tax is frozen as it is now.
        func addLine(_ line: LineItem) {
            line.sortIndex = (sortedItems.last?.sortIndex ?? -1) + 1
            items = (items ?? []) + [line]
            if sentAt != nil {
                line.frozenTaxParts = line.taxRate?.parts
            }
        }

        /// Worked out from the dates each time; never stored.
        func status(today: Date, calendar: Calendar) -> InvoiceStatus {
            InvoiceStatus(
                sentAt: sentAt,
                paidAt: paidAt,
                voidedAt: voidedAt,
                dueDate: dueDate,
                today: today,
                calendar: calendar,
            )
        }
    }
}

typealias Invoice = SchemaV1.Invoice

extension Invoice {
    enum TotalsError: Error, Equatable {
        case unknownCurrency(String)
    }

    /// Subtotal, tax grouped by rate part, and total, calculated by InvoiceKit from the lines.
    func totals() throws -> InvoiceTotals {
        guard let currency = Currency(code: currencyCode) else { throw TotalsError.unknownCurrency(currencyCode) }
        let lines = sortedItems.map {
            LineInput(
                quantity: $0.quantity,
                unitPrice: Money($0.unitPrice, currency: currency),
                taxRate: $0.taxParts,
            )
        }
        return try InvoiceTotals(currency: currency, amountsAre: amountsAre, lines: lines)
    }
}
