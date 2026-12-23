import Foundation

/// What a line contributes to the totals, before tax is worked out.
public struct LineInput: Hashable, Sendable {
    public let quantity: Decimal
    public let unitPrice: Money
    public let taxRate: TaxRateParts?

    public init(quantity: Decimal, unitPrice: Money, taxRate: TaxRateParts?) {
        self.quantity = quantity
        self.unitPrice = unitPrice
        self.taxRate = taxRate
    }
}

/// Subtotal, tax grouped by rate part, and total. Tax is rounded per line (``LineCalculation``) then summed
/// per group, so tax lines add up to the line taxes; each group also sums its taxable amounts. Groups key by name and
/// percent in first-seen order; multi-part rates are separate groups and 0% shows as a zero line.
public struct InvoiceTotals: Hashable, Sendable {
    public enum Error: Swift.Error, Hashable {
        /// A line is priced in a different currency from the invoice.
        case mixedCurrencies
    }

    public let currency: Currency
    public let lines: [LineCalculation]
    /// Sum of the lines' amounts as shown, so with tax on an inclusive invoice (decided with Spencer, 2026-12-23).
    public let subtotal: Money
    public let taxLines: [TaxLine]
    /// Sum of ``taxLines``.
    public let tax: Money
    /// Sum of the lines' amounts with tax. Not subtotal + tax: an inclusive subtotal already has it.
    public let total: Money

    public init(currency: Currency, amountsAre: AmountsAre, lines inputs: [LineInput]) throws(Error) {
        guard inputs.allSatisfy({ $0.unitPrice.currency == currency }) else { throw .mixedCurrencies }

        let lines = inputs.map {
            LineCalculation(quantity: $0.quantity, unitPrice: $0.unitPrice, taxRate: $0.taxRate, amountsAre: amountsAre)
        }

        var groups: [TaxLine] = []
        for taxLine in lines.flatMap(\.taxLines) {
            if let index = groups.firstIndex(where: { $0.name == taxLine.name && $0.percent == taxLine.percent }) {
                let group = groups[index]
                groups[index] = TaxLine(
                    name: group.name,
                    percent: group.percent,
                    amount: group.amount + taxLine.amount,
                    taxableAmount: group.taxableAmount + taxLine.taxableAmount,
                )
            } else {
                groups.append(taxLine)
            }
        }

        self.currency = currency
        self.lines = lines
        subtotal = lines.map { $0.amount(shownAs: amountsAre) }.sum(in: currency)
        taxLines = groups
        tax = groups.map(\.amount).sum(in: currency)
        total = lines.map(\.gross).sum(in: currency)
    }
}
