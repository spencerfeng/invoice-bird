import Foundation

/// An amount in one currency. Arithmetic keeps full precision; call ``rounded()`` to get to the
/// currency's minor units (cents for AUD, whole yen for JPY).
///
/// Adding or subtracting two currencies is a programming error and stops the app. Code that might
/// see mixed currencies, such as invoice totals, checks first and reports an error instead.
public struct Money: Hashable, Sendable, Codable {
    public let amount: Decimal
    public let currency: Currency

    public init(_ amount: Decimal, currency: Currency) {
        self.amount = amount
        self.currency = currency
    }

    public static func zero(_ currency: Currency) -> Money {
        Money(0, currency: currency)
    }

    /// Rounded to the currency's minor units, halves away from zero (0.005 → 0.01, -0.005 → -0.01).
    /// Never banker's rounding, which would turn 0.125 into 0.12.
    public func rounded() -> Money {
        var value = amount
        var result = Decimal()
        NSDecimalRound(&result, &value, currency.minorUnits, .plain)
        return Money(result, currency: currency)
    }

    public static func + (lhs: Money, rhs: Money) -> Money {
        precondition(lhs.currency == rhs.currency, "Adding \(lhs.currency.code) to \(rhs.currency.code)")
        return Money(lhs.amount + rhs.amount, currency: lhs.currency)
    }

    public static func - (lhs: Money, rhs: Money) -> Money {
        precondition(lhs.currency == rhs.currency, "Subtracting \(rhs.currency.code) from \(lhs.currency.code)")
        return Money(lhs.amount - rhs.amount, currency: lhs.currency)
    }

    public static func * (lhs: Money, rhs: Decimal) -> Money {
        Money(lhs.amount * rhs, currency: lhs.currency)
    }

    /// Divides with full precision. Divide last in a formula so an exact result stays exact.
    public static func / (lhs: Money, rhs: Decimal) -> Money {
        Money(lhs.amount / rhs, currency: lhs.currency)
    }
}

extension Sequence<Money> {
    /// The sum, in `currency` (which an empty sequence needs).
    func sum(in currency: Currency) -> Money {
        reduce(Money.zero(currency)) { $0 + $1 }
    }
}
