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

        func taxLine(_ component: TaxComponent, _ unrounded: Money) -> TaxLine {
            TaxLine(name: component.name, percent: component.percent, amount: unrounded.rounded())
        }

        switch amountsAre {
        case .exclusive:
            taxLines = components.map { taxLine($0, amount * $0.fraction) }
        case .inclusive:
            let combined = components.reduce(Decimal(0)) { $0 + $1.fraction }
            taxLines = components.map { taxLine($0, amount * $0.fraction / (1 + combined)) }
        case .noTax:
            taxLines = []
        }
        tax = taxLines.map(\.amount).sum(in: amount.currency)
        net = amountsAre == .inclusive ? amount - tax : amount
        gross = net + tax
    }
}
