import Foundation
import InvoiceKit

extension Money {
    /// A line's amount as typed, before tax: quantity × unit price, rounded the way InvoiceKit rounds every line.
    static func lineAmount(quantity: Decimal, unitPrice: Decimal, currency: Currency) -> Money {
        LineCalculation(
            quantity: quantity,
            unitPrice: Money(unitPrice, currency: currency),
            taxRate: nil,
            amountsAre: .exclusive,
        ).net
    }

    /// "$1,800.00" in the iPhone's own style; another currency reads like "EUR 300.00" in Australia.
    func text(locale: Locale = .current) -> String {
        amount.formatted(.currency(code: currency.code).locale(locale))
    }
}
