public extension TaxSetupInput.Missing {
    /// The grey line under Finish setup (DESIGN.md, Saving and validation).
    func message(for tax: CountryTax) -> String {
        switch self {
        case .rate: "Enter a rate, or turn on “\(tax.notRegisteredLabel)”."
        case .fixRate: "Fix the rate above to continue."
        case let .rateFor(name): "Add the rate for \(name)."
        case .emptyRow: "Fill in or remove the empty rate."
        }
    }
}

public extension TaxRateInput.PercentProblem {
    /// Shown under the % field once the user leaves it.
    var message: String {
        switch self {
        case .outOfRange: "Enter a rate from 0 to 100%."
        case .tooManyDecimals: "Use up to 3 decimals."
        case .notANumber: "Enter a number, like 10."
        }
    }
}
