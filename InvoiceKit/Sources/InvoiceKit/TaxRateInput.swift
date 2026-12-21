import Foundation

/// A tax rate as the user is typing it, in setup or Settings › Tax: a name and a % as text, and for Canada
/// and India an optional second part (GST + PST or QST, CGST + SGST) charged alongside it.
public struct TaxRateInput: Hashable, Sendable {
    /// One name and % as typed.
    public struct Part: Hashable, Sendable {
        public var name: String
        public var percent: String

        public init(name: String, percent: String) {
            self.name = name
            self.percent = percent
        }

        /// The name without surrounding spaces.
        var trimmedName: String {
            name.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        /// No % typed yet: incomplete, never an error.
        var percentIsEmpty: Bool {
            percent.trimmingCharacters(in: .whitespaces).isEmpty
        }

        /// Nothing typed at all.
        var isBlank: Bool {
            trimmedName.isEmpty && percentIsEmpty
        }
    }

    public var name: String
    public var percent: String
    public var secondPart: Part?

    /// The first part on its own.
    var firstPart: Part {
        Part(name: name, percent: percent)
    }

    public init(name: String, percent: String) {
        self.name = name
        self.percent = percent
    }

    /// What's wrong with a typed %, shown under the field once the user leaves it.
    public enum PercentProblem: Error, Hashable, Sendable {
        /// Not a plain number, e.g. "10abc" or "1e2".
        case notANumber
        /// "Enter a rate from 0 to 100%."
        case outOfRange
        /// More than 3 decimals, e.g. "9.9751".
        case tooManyDecimals
    }

    /// The most decimals a rate can have, enough for Quebec's 9.975%.
    static let maxDecimals = 3

    /// The checks on one part's fields.
    public struct PartValidation: Hashable, Sendable {
        public let percentProblem: PercentProblem?
        /// A % is typed but the name is blank: "Give this rate a name, like GST."
        public let nameMissing: Bool
    }

    /// The outcome of checking what was typed.
    public struct Validation: Hashable, Sendable {
        /// The rate, when everything needed is filled in and valid.
        public let parts: TaxRateParts?
        public let percentProblem: PercentProblem?
        public let nameMissing: Bool
        /// The second part's own checks, when there is a second part.
        public let secondPart: PartValidation?
    }

    /// Checks the input, reading the % with `locale`'s decimal separator. An empty % is incomplete rather than
    /// wrong, so it gives no problem: an empty required field is never shown in red.
    public func validated(locale: Locale) -> Validation {
        let first = Self.check(firstPart, locale: locale)
        guard let secondPart else {
            return Validation(
                parts: first.component.map { TaxRateParts(components: [$0]) },
                percentProblem: first.validation.percentProblem,
                nameMissing: first.validation.nameMissing,
                secondPart: nil,
            )
        }
        let second = Self.check(secondPart, locale: locale)
        let parts = first.component.flatMap { first in
            second.component.map { TaxRateParts(components: [first, $0]) }
        }
        return Validation(
            parts: parts,
            percentProblem: first.validation.percentProblem,
            nameMissing: first.validation.nameMissing,
            secondPart: second.validation,
        )
    }

    /// One part's checks, and its component when it is complete and valid.
    private static func check(_ part: Part, locale: Locale) -> (validation: PartValidation, component: TaxComponent?) {
        let trimmedName = part.trimmedName
        guard !part.percentIsEmpty else {
            return (PartValidation(percentProblem: nil, nameMissing: false), nil)
        }
        let nameMissing = trimmedName.isEmpty
        switch checkPercent(part.percent, locale: locale) {
        case let .failure(problem):
            return (PartValidation(percentProblem: problem, nameMissing: nameMissing), nil)
        case let .success(value):
            let component = nameMissing ? nil : TaxComponent(name: trimmedName, percent: value)
            return (PartValidation(percentProblem: nil, nameMissing: nameMissing), component)
        }
    }

    private static func checkPercent(_ text: String, locale: Locale) -> Result<Decimal, PercentProblem> {
        guard let typed = DecimalText.parse(text, locale: locale) else { return .failure(.notANumber) }
        guard typed.value >= 0, typed.value <= 100 else { return .failure(.outOfRange) }
        guard typed.decimals <= maxDecimals else { return .failure(.tooManyDecimals) }
        return .success(typed.value)
    }
}

public extension TaxRateInput.Validation {
    /// Whether any field of the rate, including its second part, shows a problem in red.
    var hasProblem: Bool {
        percentProblem != nil || nameMissing
            || secondPart?.percentProblem != nil || secondPart?.nameMissing == true
    }
}
