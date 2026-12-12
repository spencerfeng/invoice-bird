import Foundation

/// Net, tax and gross for one invoice line.
///
/// Quantity × unit price is rounded to the currency's minor units first. Then each tax part is
/// calculated from that amount and rounded on its own:
/// - exclusive: tax = net × r, gross = net + tax
/// - inclusive: tax = gross × r / (1 + R), where R is the sum of all parts; net = gross − tax
/// - no tax: tax = 0
///
/// The division comes last so an exact half cent stays exact and rounds up; dividing by (1 + R) first
/// would leave 0.004999… for £0.03 at 20% and round it down.
public struct LineCalculation: Hashable, Sendable {
    public let net: Money
    public let tax: Money
    public let gross: Money
    /// One entry per rate part, in the rate's order. Empty when the line has no rate or the invoice has no tax.
    public let taxLines: [TaxLine]

    public init(quantity: Decimal, unitPrice: Money, taxRate: TaxRateParts?, amountsAre: AmountsAre) {
        let amount = (unitPrice * quantity).rounded()
        let components = taxRate?.components ?? []

        let taxes: [(component: TaxComponent, amount: Money)]
        switch amountsAre {
        case .exclusive:
            taxes = components.map { ($0, (amount * $0.fraction).rounded()) }
        case .inclusive:
            let combined = components.reduce(Decimal(0)) { $0 + $1.fraction }
            taxes = components.map { ($0, (amount * $0.fraction / (1 + combined)).rounded()) }
        case .noTax:
            taxes = []
        }
        let tax = taxes.map(\.amount).sum(in: amount.currency)
        let net = amountsAre == .inclusive ? amount - tax : amount

        self.net = net
        self.tax = tax
        gross = net + tax
        // Every part of the rate is charged on the whole line's before-tax amount (not compounded).
        taxLines = taxes.map {
            TaxLine(name: $0.component.name, percent: $0.component.percent, amount: $0.amount, taxableAmount: net)
        }
    }
}
