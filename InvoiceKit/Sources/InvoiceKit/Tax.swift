import Foundation

/// Whether the prices on an invoice already include tax.
public enum AmountsAre: String, Hashable, Sendable, Codable {
    /// Prices are before tax; tax is added on top.
    case exclusive
    /// Prices include tax; tax is the part of the price that is tax.
    case inclusive
    /// No tax is charged, whatever rate a line carries.
    case noTax
}

/// One named part of a rate, like "QST 9.975%".
public struct TaxComponent: Hashable, Sendable, Codable {
    public let name: String
    /// Percent, so 10 means 10%.
    public let percent: Decimal

    public init(name: String, percent: Decimal) {
        self.name = name
        self.percent = percent
    }

    var fraction: Decimal {
        percent / 100
    }
}

/// A rate's parts applied to a line: one, or several charged together, each calculated and rounded on its own; none is
/// no tax. Separate from the app's `TaxRate` model, which converts to this; lines store a copy so sent invoices keep
/// their rates.
public struct TaxRateParts: Hashable, Sendable, Codable {
    public let components: [TaxComponent]

    public init(components: [TaxComponent]) {
        self.components = components
    }

    /// A single-part rate.
    public init(name: String, percent: Decimal) {
        self.init(components: [TaxComponent(name: name, percent: percent)])
    }
}

/// Tax for one rate part as the invoice shows it.
public struct TaxLine: Hashable, Sendable, Codable {
    public let name: String
    public let percent: Decimal
    /// The tax.
    public let amount: Money
    /// The net amount taxed: its lines' sum. Carried, since it can't be worked back from ``amount`` at 0% and drifts
    /// with per-line rounding.
    public let taxableAmount: Money

    public init(name: String, percent: Decimal, amount: Money, taxableAmount: Money) {
        self.name = name
        self.percent = percent
        self.amount = amount
        self.taxableAmount = taxableAmount
    }
}
