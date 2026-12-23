import Foundation

/// A line as typed in the item sheet (board ItemEdit), checked per DESIGN.md's saving rules: empty fields are
/// unfinished, never errors; anything typed must make sense. Problems come back as kinds, so the app supplies the
/// words.
public struct LineItemInput: Hashable, Sendable {
    public var name: String
    public var description: String
    public var quantity: String
    public var unitPrice: String

    public init(name: String, description: String, quantity: String, unitPrice: String) {
        self.name = name
        self.description = description
        self.quantity = quantity
        self.unitPrice = unitPrice
    }

    public enum QuantityProblem: Hashable, Sendable {
        case notANumber, notPositive, tooManyDecimals
    }

    public enum PriceProblem: Hashable, Sendable {
        case notANumber, negative, tooManyDecimals
    }

    /// A finished line's numbers.
    public struct Line: Hashable, Sendable {
        public let quantity: Decimal
        public let unitPrice: Money

        public init(quantity: Decimal, unitPrice: Money) {
            self.quantity = quantity
            self.unitPrice = unitPrice
        }
    }

    public struct Validation: Hashable, Sendable {
        /// Neither a name nor a description; either one is enough.
        public let labelMissing: Bool
        public let quantityProblem: QuantityProblem?
        public let priceProblem: PriceProblem?
        /// The quantity and price once they're filled in and right, named or not: for live amounts.
        public let numbers: Line?

        /// The finished line: the numbers, once there's a name or a description too.
        public var line: Line? {
            labelMissing ? nil : numbers
        }
    }

    static let maxQuantityDecimals = 3
    /// Unit prices can go past cents (a $0.125 per-word rate is real); line amounts are rounded per line.
    static let maxPriceDecimals = 4

    public func validated(currency: Currency, locale: Locale) -> Validation {
        let quantityCheck = Self.check(quantity, locale: locale) { value, decimals -> QuantityProblem? in
            if value <= 0 {
                return .notPositive
            }
            return decimals > Self.maxQuantityDecimals ? .tooManyDecimals : nil
        }
        let priceCheck = Self.check(unitPrice, locale: locale) { value, decimals -> PriceProblem? in
            if value < 0 {
                return .negative
            }
            return decimals > Self.maxPriceDecimals ? .tooManyDecimals : nil
        }
        let quantityProblem: QuantityProblem? = quantityCheck.unparsable ? .notANumber : quantityCheck.problem
        let priceProblem: PriceProblem? = priceCheck.unparsable ? .notANumber : priceCheck.problem
        var numbers: Line?
        if
            quantityProblem == nil, priceProblem == nil, let quantity = quantityCheck.value,
            let price = priceCheck.value
        {
            numbers = Line(quantity: quantity, unitPrice: Money(price, currency: currency))
        }
        return Validation(
            labelMissing: name.isBlank && description.isBlank,
            quantityProblem: quantityProblem,
            priceProblem: priceProblem,
            numbers: numbers,
        )
    }

    /// An empty field gives no value and no problem; text that isn't a number is `unparsable`.
    private static func check<Problem>(
        _ text: String,
        locale: Locale,
        rule: (Decimal, Int) -> Problem?,
    ) -> (value: Decimal?, problem: Problem?, unparsable: Bool) {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return (nil, nil, false) }
        guard let typed = DecimalText.parse(text, locale: locale) else { return (nil, nil, true) }
        let problem = rule(typed.value, typed.decimals)
        return (problem == nil ? typed.value : nil, problem, false)
    }
}
