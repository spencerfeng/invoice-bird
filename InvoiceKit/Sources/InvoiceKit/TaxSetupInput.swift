import Foundation

/// The setup's tax step as the user is filling it in: "I'm not registered", Plus or Including tax, and the
/// rates they typed.
public struct TaxSetupInput: Hashable, Sendable {
    public var notRegistered = false
    /// "Your prices are usually": Plus tax (exclusive) or Including tax (inclusive).
    public var amountsAre = AmountsAre.exclusive
    public var rates: [TaxRateInput]

    public init(rates: [TaxRateInput]) {
        self.rates = rates
    }

    /// What finishing the step saves.
    public enum Result: Hashable, Sendable {
        /// New invoices default to No tax and tax rows are hidden.
        case notRegistered
        /// The rates in the order typed (the first becomes the default) and the default Amounts are.
        case rates([TaxRateParts], amountsAre: AmountsAre)
    }

    /// Why Finish setup is greyed out, for the one line under it.
    public enum Missing: Hashable, Sendable {
        /// No rate typed anywhere: "Enter a rate, or turn on "I'm not registered for GST"."
        case rate
        /// A rate has a problem shown in red under its fields: "Fix the rate above to continue."
        case fixRate
        /// A rate, or a second part, with a name but no % yet: "Add the rate for GST free."
        case rateFor(String)
        /// A row (or second part) left completely blank: "Fill in or remove the empty rate."
        case emptyRow
    }

    public struct Validation: Hashable, Sendable {
        /// What Finish setup saves, or nil while the step can't be finished.
        public let result: Result?
        public let missing: Missing?
        /// Each row's own checks, in order, for the messages under its fields.
        public let rows: [TaxRateInput.Validation]
    }

    /// Checks the step. Every row needs a name and a %, or must be removed, so nothing typed is ever dropped
    /// and the first row is always the default. "Not registered" finishes whatever the rows say, since they
    /// are hidden then.
    public func validated(locale: Locale) -> Validation {
        let rows = rates.map { $0.validated(locale: locale) }
        func finding(_ missing: Missing) -> Validation {
            Validation(result: nil, missing: missing, rows: rows)
        }
        if notRegistered {
            return Validation(result: .notRegistered, missing: nil, rows: rows)
        }
        if rows.contains(where: \.hasProblem) {
            return finding(.fixRate)
        }
        let parts = rates.flatMap { [$0.firstPart] + [$0.secondPart].compactMap(\.self) }
        if parts.allSatisfy(\.percentIsEmpty) {
            return finding(.rate)
        }
        if let incomplete = parts.first(where: \.percentIsEmpty) {
            return finding(incomplete.isBlank ? .emptyRow : .rateFor(incomplete.trimmedName))
        }
        return Validation(result: .rates(rows.compactMap(\.parts), amountsAre: amountsAre), missing: nil, rows: rows)
    }
}
