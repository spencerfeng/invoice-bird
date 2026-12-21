import Foundation
import InvoiceKit
import SwiftData

extension SchemaV1 {
    @Model
    final class LineItem {
        /// What was sold. Not `description`, which SwiftData models can't use.
        var itemDescription: String = ""
        var quantity: Decimal = 1
        var unitPrice: Decimal = 0
        var sortIndex: Int = 0
        var invoice: Invoice?
        /// The rate picked from the user's list; a draft follows its current parts. Set it with ``setTaxRate(_:)`` so a
        /// sent invoice freezes it.
        var taxRate: TaxRate?
        /// The rate's parts copied when the invoice is sent (or the line's rate changes after), so rate edits never
        /// change a sent invoice. Ignored on drafts.
        var frozenTaxParts: TaxRateParts?

        init(itemDescription: String, quantity: Decimal, unitPrice: Decimal, taxRate: TaxRate?) {
            self.itemDescription = itemDescription
            self.quantity = quantity
            self.unitPrice = unitPrice
            self.taxRate = taxRate
        }

        /// The parts used for totals and the PDF: the frozen copy once sent (nil is no tax), otherwise the rate now.
        var taxParts: TaxRateParts? {
            isFrozen ? frozenTaxParts : taxRate?.parts
        }

        /// Whether the invoice has been sent, so this line's tax no longer follows its rate.
        var isFrozen: Bool {
            invoice?.sentAt != nil
        }

        /// Picks the line's rate. On a sent invoice the rate's parts are frozen as they are now.
        func setTaxRate(_ rate: TaxRate?) {
            taxRate = rate
            if isFrozen {
                frozenTaxParts = rate?.parts
            }
        }
    }
}

typealias LineItem = SchemaV1.LineItem
