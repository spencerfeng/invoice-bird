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

    /// "$1,800.00" in the iPhone's style; another currency reads like "EUR 300.00" in Australia.
    func text(locale: Locale = .current) -> String {
        amount.formatted(.currency(code: currency.code).locale(locale))
    }

    /// For an amount with its currency code beside it (PDF, email), Xero style (decided with Spencer, 2026-12-19): the
    /// short symbol, or just the number where there is none (CHF), so the code isn't written twice. Amounts are never
    /// negative here.
    func textBesideCode(locale: Locale = .current) -> String {
        let narrow = amount.formatted(.currency(code: currency.code).presentation(.narrow).locale(locale))
        guard narrow.contains(currency.code) else { return narrow }
        return narrow.replacingOccurrences(of: currency.code, with: "")
            .trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "\u{00A0}\u{202F}")))
    }
}
