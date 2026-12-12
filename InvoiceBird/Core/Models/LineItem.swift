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
        var unit: String = ""
        var sortIndex: Int = 0
        var invoice: Invoice?
        /// The rate picked from the user's list. A draft follows its current parts. Set it with
        /// ``setTaxRate(_:)`` so a sent invoice freezes the new rate.
        var taxRate: TaxRate?
        /// A copy of the rate's parts made when the invoice is sent (or when the line is added or its rate
        /// picked after that), so later edits to the rate never change a sent invoice. Ignored on a draft.
        var frozenTaxParts: TaxRateParts?

        init(itemDescription: String, quantity: Decimal, unitPrice: Decimal, taxRate: TaxRate?) {
            self.itemDescription = itemDescription
            self.quantity = quantity
            self.unitPrice = unitPrice
            self.taxRate = taxRate
        }

        /// The parts totals and the PDF use: on a sent invoice the frozen copy (nil meaning no tax), otherwise
        /// the rate as it is now.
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
