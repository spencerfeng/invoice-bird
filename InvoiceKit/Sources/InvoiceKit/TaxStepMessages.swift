public extension TaxSetupInput.Missing {
    /// The grey line under Finish setup (DESIGN.md, Saving and validation).
    func message(for tax: CountryTax) -> String {
        switch self {
        case .rate: String(
                localized: "Enter a rate, or turn on “\(tax.notRegisteredLabel)”.",
                bundle: .module,
                comment: "Under Finish setup; the switch's label, such as I'm not registered for GST",
            )
        case .fixRate: String(
                localized: "Fix the rate above to continue.",
                bundle: .module,
                comment: "Under Finish setup",
            )
        case let .rateFor(name): String(
                localized: "Add the rate for \(name).",
                bundle: .module,
                comment: "Under Finish setup; a rate's name, such as GST",
            )
        case .emptyRow: String(
                localized: "Fill in or remove the empty rate.",
                bundle: .module,
                comment: "Under Finish setup",
            )
        }
    }
}

public extension TaxRateInput.PercentProblem {
    /// Shown under the % field once the user leaves it.
    var message: String {
        switch self {
        case .outOfRange: String(
                localized: "Enter a rate from 0 to 100%.",
                bundle: .module,
                comment: "Under a rate's % field",
            )
        case .tooManyDecimals: String(
                localized: "Use up to 3 decimals.",
                bundle: .module,
                comment: "Under a rate's % field",
            )
        case .notANumber: String(
                localized: "Enter a number, like 10.",
                bundle: .module,
                comment: "Under a rate's % field",
            )
        }
    }
}
