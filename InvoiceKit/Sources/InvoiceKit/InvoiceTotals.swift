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

/// The totals block of an invoice: subtotal before tax, tax grouped by rate part, and total.
///
/// Tax is calculated and rounded per line (see ``LineCalculation``), then summed per group, so the
/// tax lines always add up to the sum of the line taxes. Each group also sums the before-tax amounts it
/// was charged on, for "GST 10% on $1,500.00". Groups are keyed by name and percent, in the
/// order they first appear; the parts of a multi-part rate are separate groups, and a 0% rate shows as
/// a zero line. The subtotal is before tax on inclusive invoices too.
public struct InvoiceTotals: Hashable, Sendable {
    public enum Error: Swift.Error, Hashable {
        /// A line is priced in a different currency from the invoice.
        case mixedCurrencies
    }

    public let currency: Currency
    public let lines: [LineCalculation]
    /// Sum of the lines' amounts before tax.
    public let subtotal: Money
    public let taxLines: [TaxLine]
    /// Sum of ``taxLines``.
    public let tax: Money
    /// ``subtotal`` + ``tax``.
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
        subtotal = lines.map(\.net).sum(in: currency)
        taxLines = groups
        tax = groups.map(\.amount).sum(in: currency)
        total = subtotal + tax
    }
}
