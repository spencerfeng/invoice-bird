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

/// One named part of a tax rate, e.g. "QST 9.975%".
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

/// The parts of a tax rate as applied to a line: one ("GST 10%") or several charged together
/// ("GST 5% + QST 9.975%"). Each part is calculated and rounded on its own. No parts means no tax.
///
/// Named apart from the app's saved `TaxRate` model, which converts to this to calculate. Lines store a
/// copy of these parts, so a sent invoice keeps the rates it was sent with.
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

/// Tax for one rate part, as shown on the invoice: "GST 10% on $1,500.00  $150.00".
public struct TaxLine: Hashable, Sendable, Codable {
    public let name: String
    public let percent: Decimal
    /// The tax.
    public let amount: Money
    /// The before-tax amount the tax was charged on: the sum of its lines' net amounts. Carried rather than
    /// worked back from ``amount``, which can't be done for 0% and drifts with per-line rounding.
    public let taxableAmount: Money

    public init(name: String, percent: Decimal, amount: Money, taxableAmount: Money) {
        self.name = name
        self.percent = percent
        self.amount = amount
        self.taxableAmount = taxableAmount
    }
}
