import Foundation

/// The price a line needs when Amounts are changes, so its total stays (QuickBooks style): the line's amount is
/// converted first, then divided by the quantity.
public enum PriceConversion {
    /// Decimals a converted price can have, the same as a typed one.
    public static let maxDecimals = LineItemInput.maxPriceDecimals

    /// `price` as typed in `source`, for `target`. No tax is the price before tax. A line without tax keeps its price.
    /// Some totals still move slightly (DESIGN.md, Tax).
    public static func unitPrice(
        _ price: Money,
        quantity: Decimal,
        taxRate: TaxRateParts?,
        from source: AmountsAre,
        to target: AmountsAre,
    ) -> Money {
        guard source != target, quantity > 0 else { return price }
        // A price typed with no tax is a price before tax.
        let line = LineCalculation(
            quantity: quantity,
            unitPrice: price,
            taxRate: taxRate,
            amountsAre: source == .noTax ? .exclusive : source,
        )
        let wanted = line.amount(shownAs: target)
        guard wanted != line.amount(shownAs: source) else { return price }
        return fewestDecimals(for: wanted, quantity: quantity)
    }

    /// The price with the fewest decimals, from the currency's own, whose line amount is `amount`.
    private static func fewestDecimals(for amount: Money, quantity: Decimal) -> Money {
        let exact = (amount / quantity).amount
        let fewest = min(amount.currency.minorUnits, maxDecimals)
        let prices = (fewest ... maxDecimals).map { decimals in
            var value = exact
            var result = Decimal()
            NSDecimalRound(&result, &value, decimals, .plain)
            return Money(result, currency: amount.currency)
        }
        return prices.first { ($0 * quantity).rounded() == amount } ?? prices[prices.count - 1]
    }
}
