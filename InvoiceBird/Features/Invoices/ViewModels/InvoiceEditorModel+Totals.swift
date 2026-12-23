import Foundation
import InvoiceKit

/// The editor's Totals card and item captions (board InvoiceEditor), worked out by InvoiceKit from the lines.
extension InvoiceEditorModel {
    /// A tax row in the Totals card: "GST 10%" and its amount.
    struct TaxRow: Equatable {
        let label: String
        let amount: String
    }

    /// The Totals card: Subtotal, a row per tax rate part, and Total due, as text.
    struct Summary: Equatable {
        let subtotal: String
        let taxRows: [TaxRow]
        let total: String
    }

    /// Nil only if the currency or the lines can't be totalled (an unknown currency code).
    func summary(locale: Locale = .current) -> Summary? {
        guard let totals else { return nil }
        return Summary(
            subtotal: totals.subtotal.text(locale: locale),
            taxRows: totals.taxLines.map { taxLine in
                let rate = "\(taxLine.name) \(TaxRateParts.percentText(taxLine.percent))"
                return TaxRow(
                    label: amountsAre == .inclusive ? String(localized: "Includes \(rate)") : rate,
                    amount: taxLine.amount.text(locale: locale),
                )
            },
            total: totals.total.text(locale: locale),
        )
    }

    /// The amount on the right of an item: quantity × unit price as shown, rounded to the currency.
    func amountText(for line: Line, locale: Locale = .current) -> String {
        guard let currency else { return "" }
        return Money.lineAmount(quantity: line.quantity, unitPrice: line.unitPrice, currency: currency)
            .text(locale: locale)
    }

    /// The line under an item's description: quantity, price and tax, without the tax when the invoice has none.
    func caption(for line: Line, locale: Locale = .current) -> String {
        let unitPrice = currency.map { Money(line.unitPrice, currency: $0) }
        let price = unitPrice?.priceText(locale: locale) ?? "\(line.unitPrice)"
        let amount = "\(line.quantity.formatted(.number.locale(locale))) × \(price)"
        guard amountsAre != .noTax else { return amount }
        let rate = line.taxRate?.parts.lineLabel ?? String(localized: "No tax")
        return "\(amount) · \(rate)"
    }

    /// The invoice's currency; nil only for a code no currency has (the editor can't price lines then).
    var currency: Currency? {
        Currency(code: currencyCode)
    }

    private var totals: InvoiceTotals? {
        guard let currency else { return nil }
        let inputs = lines.map {
            LineInput(
                quantity: $0.quantity,
                unitPrice: Money($0.unitPrice, currency: currency),
                taxRate: $0.taxRate?.parts,
            )
        }
        return try? InvoiceTotals(currency: currency, amountsAre: amountsAre, lines: inputs)
    }
}
