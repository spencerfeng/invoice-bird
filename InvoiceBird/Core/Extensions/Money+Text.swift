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

    /// For an amount whose currency's code is given beside it, on the PDF ("Total AUD $2,580.00") and in the email
    /// ("$2,580.00 AUD"), Xero style (decided with Spencer, 2026-12-19): the currency's short symbol ("$", "£",
    /// "€"), or just the number where it has none (CHF), so the code is never written twice. Invoice amounts are never
    /// negative (quantities are above 0, rates and tax 0 or more), where removing a code would leave "- 2,580.00".
    func textBesideCode(locale: Locale = .current) -> String {
        let narrow = amount.formatted(.currency(code: currency.code).presentation(.narrow).locale(locale))
        guard narrow.contains(currency.code) else { return narrow }
        return narrow.replacingOccurrences(of: currency.code, with: "")
            .trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "\u{00A0}\u{202F}")))
    }
}
