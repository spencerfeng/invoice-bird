import Foundation
import InvoiceKit

/// Switching Amounts are, as QuickBooks does: each line's price is converted so its total stays. Unlike QuickBooks, No
/// tax and back keeps each line's rate, and going back restores the typed price.
extension InvoiceEditorModel {
    /// Converts from the prices as typed, never from converted ones, so switching back and forth can't drift.
    func convertPrices(from old: AmountsAre) {
        guard old != amountsAre, let currency else { return }
        lines = lines.map { $0.converted(from: old, to: amountsAre, currency: currency) }
    }
}

extension InvoiceEditorModel.Line {
    /// A price, with the Amounts are and tax it was typed under.
    struct TypedPrice: Equatable {
        let amount: Decimal
        let amountsAre: AmountsAre
        let percents: [Decimal]
        /// A recent item's own tax, still inside `amount`, when the line charges a different one.
        var replacedTax: TaxRateParts?

        /// Once the rate charges something else, the price on screen is the one to go by.
        func holds(for tax: TaxRateParts?) -> Bool {
            percents == tax?.percents ?? []
        }

        /// Whether an invoice with these amounts shows it as typed, so there's nothing to remember.
        func isShown(in mode: AmountsAre) -> Bool {
            amountsAre == mode && replacedTax == nil
        }

        func converted(to target: AmountsAre, quantity: Decimal, tax: TaxRateParts?, currency: Currency) -> Decimal {
            var price = Money(amount, currency: currency)
            var source = amountsAre
            if let replacedTax {
                price = PriceConversion.unitPrice(
                    price, quantity: quantity, taxRate: replacedTax, from: source, to: .noTax,
                )
                source = .noTax
            }
            return PriceConversion.unitPrice(
                price, quantity: quantity, taxRate: tax, from: source, to: target,
            ).amount
        }
    }

    /// The tax an item was sent with, and the rate it came from (nil once deleted).
    struct SentTax {
        let rate: TaxRate?
        let parts: TaxRateParts

        /// Whether the rate now has another name or %, so the two need telling apart.
        var isChanged: Bool {
            rate.unlessGone?.parts != parts
        }
    }

    /// A line whose rate was deleted after a switch keeps the price it shows.
    func converted(from old: AmountsAre, to new: AmountsAre, currency: Currency) -> Self {
        var line = self
        let kept = typedPrice.flatMap { $0.holds(for: taxParts) ? $0 : nil }
        let typed = kept ?? TypedPrice(amount: unitPrice, amountsAre: old, percents: taxParts?.percents ?? [])
        line.unitPrice = typed.converted(to: new, quantity: quantity, tax: taxParts, currency: currency)
        line.typedPrice = typed.isShown(in: new) ? nil : typed
        return line
    }
}
