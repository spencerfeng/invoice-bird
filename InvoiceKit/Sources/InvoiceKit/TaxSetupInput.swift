import Foundation

/// The setup tax step as filled in: not registered, exclusive or inclusive, and the typed rates.
public struct TaxSetupInput: Hashable, Sendable {
    public var notRegistered = false
    /// Whether prices are usually exclusive or inclusive of tax.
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

    /// Why Finish Setup is greyed out, for the one line under it.
    public enum Missing: Hashable, Sendable {
        /// No rate typed anywhere.
        case rate
        /// A rate shows an error under its fields.
        case fixRate
        /// A rate or second part has a name but no % yet.
        case rateFor(String)
        /// A row or second part left blank.
        case emptyRow
    }

    public struct Validation: Hashable, Sendable {
        /// What Finish Setup saves, or nil while the step can't be finished.
        public let result: Result?
        public let missing: Missing?
        /// Each row's own checks, in order, for the messages under its fields.
        public let rows: [TaxRateInput.Validation]
    }

    /// Checks the step. Every row needs a name and % or must be removed, so nothing typed is dropped and the first row
    /// is the default. Not registered finishes regardless, since the rows are hidden.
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
