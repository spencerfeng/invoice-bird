import Foundation
import InvoiceKit
import Observation

/// The Add item / Edit item sheet (board ItemEdit, ✕ / ✓): description, quantity, rate and tax,
/// with the line's amounts worked out as you type. Changes reach the invoice only on ✓.
@Observable
@MainActor
final class ItemEditModel {
    var description = ""
    var quantity = "1"
    var unitPrice = ""
    var taxRate: TaxRate?

    let isNew: Bool
    private var quantityFeedback = FieldFeedback<String>()
    private var priceFeedback = FieldFeedback<String>()
    /// The rates to pick from (not archived).
    let rates: [TaxRate]
    private let lineID: InvoiceEditorModel.Line.ID?
    private let amountsAre: AmountsAre
    private let currency: Currency
    private let locale: Locale

    /// A new item when `line` is nil; its rate starts as the default rate.
    init(
        line: InvoiceEditorModel.Line?,
        rates: [TaxRate],
        defaultRate: TaxRate?,
        amountsAre: AmountsAre,
        currency: Currency,
        locale: Locale = .current,
    ) {
        // A line whose rate was archived since keeps it, listed (and marked) so the tick has somewhere to go.
        if let kept = line?.taxRate, !rates.contains(where: { $0 === kept }) {
            self.rates = rates + [kept]
        } else {
            self.rates = rates
        }
        self.amountsAre = amountsAre
        self.currency = currency
        self.locale = locale
        isNew = line == nil
        lineID = line?.id
        taxRate = defaultRate
        guard let line else { return }
        description = line.description
        quantity = Self.text(line.quantity, locale: locale)
        unitPrice = Self.text(line.unitPrice, locale: locale)
        taxRate = line.taxRate
    }

    /// A number as the user would type it: the iPhone's decimal separator, no thousands separators (an Indian
    /// "1,50,000" or a Swiss "1'234'567" would be harder to edit), no trailing zeros.
    private static func text(_ value: Decimal, locale: Locale) -> String {
        value.formatted(.number.locale(locale).grouping(.never))
    }

    /// A rate in the list: "GST 10%", "GST free", or "Old GST 12% (archived)".
    func label(for rate: TaxRate) -> String {
        let label = rate.parts.lineLabel
        return rate.isArchived ? String(localized: "\(label) (archived)") : label
    }

    /// "Amount (excl. tax)", or just "Amount" on an invoice with no tax.
    var netLabel: String {
        amountsAre == .noTax ? String(localized: "Amount") : String(localized: "Amount (excl. tax)")
    }

    /// The symbol in front of the Rate field: "$" for Australian dollars on an Australian iPhone.
    var currencySymbol: String {
        var components = Locale.Components(locale: locale)
        components.currency = Locale.Currency(currency.code)
        return Locale(components: components).currencySymbol ?? currency.code
    }

    /// The Tax rate list shows only when the invoice charges tax and there are rates to pick.
    var showsTaxRates: Bool {
        amountsAre != .noTax && !rates.isEmpty
    }

    // MARK: Quantity buttons

    func increase() {
        let current = typedQuantity ?? 0
        quantity = Self.text(current + 1, locale: locale)
    }

    /// Steps down by one, stopping at one.
    func decrease() {
        guard let current = typedQuantity, current > 1 else { return }
        quantity = Self.text(max(1, current - 1), locale: locale)
    }

    var canDecrease: Bool {
        (typedQuantity ?? 0) > 1
    }

    private var typedQuantity: Decimal? {
        DecimalText.parse(quantity, locale: locale)?.value
    }

    // MARK: Amounts

    /// The card at the bottom: "Amount (excl. tax)", the tax, and "Line total".
    struct Amounts: Equatable {
        let net: String
        /// "GST 10%", "GST free"; nil when the invoice has no tax.
        let taxLabel: String?
        let tax: String
        let total: String
    }

    /// Nil until the quantity and price make sense.
    var amounts: Amounts? {
        guard let line = validation.numbers else { return nil }
        let parts = amountsAre == .noTax ? nil : taxRate?.parts
        let calculation = LineCalculation(
            quantity: line.quantity,
            unitPrice: line.unitPrice,
            taxRate: parts,
            amountsAre: amountsAre,
        )
        return Amounts(
            net: calculation.net.text(locale: locale),
            taxLabel: parts?.lineLabel,
            tax: calculation.tax.text(locale: locale),
            total: calculation.gross.text(locale: locale),
        )
    }

    // MARK: Field errors (shown after leaving the field, cleared once fixed)

    var quantityError: String? {
        quantityFeedback.shown
    }

    func quantityEdited() {
        quantityFeedback.edited(problem: quantityProblem)
    }

    func leftQuantity() {
        quantityFeedback.left(problem: quantityProblem)
    }

    var priceError: String? {
        priceFeedback.shown
    }

    func priceEdited() {
        priceFeedback.edited(problem: priceProblem)
    }

    func leftPrice() {
        priceFeedback.left(problem: priceProblem)
    }

    private var quantityProblem: String? {
        switch validation.quantityProblem {
        case .notANumber: String(localized: "Enter a number, like 2.")
        case .notPositive: String(localized: "Enter a quantity above 0.")
        case .tooManyDecimals: String(localized: "Use up to 3 decimals.")
        case nil: nil
        }
    }

    private var priceProblem: String? {
        switch validation.priceProblem {
        case .notANumber: String(localized: "Enter a number, like 95.")
        case .negative: String(localized: "Enter a rate of 0 or more.")
        case .tooManyDecimals: String(localized: "Use up to 4 decimals.")
        case nil: nil
        }
    }

    /// A recent-item chip: fills in its description, rate and tax, quantity back to one. The rate is
    /// kept only if it's still on offer (not archived).
    func use(_ recent: InvoiceEditorModel.Line) {
        description = recent.description
        quantity = Self.text(1, locale: locale)
        unitPrice = Self.text(recent.unitPrice, locale: locale)
        if let rate = recent.taxRate, rates.contains(where: { $0 === rate }) {
            taxRate = rate
        }
        quantityEdited()
        priceEdited()
    }

    /// The line for the invoice, or nil while something is missing or wrong.
    func makeLine() -> InvoiceEditorModel.Line? {
        guard let line = validation.line else { return nil }
        return InvoiceEditorModel.Line(
            id: lineID ?? UUID(),
            description: description.trimmingCharacters(in: .whitespacesAndNewlines),
            quantity: line.quantity,
            unitPrice: line.unitPrice.amount,
            taxRate: taxRate,
        )
    }

    private var validation: LineItemInput.Validation {
        LineItemInput(description: description, quantity: quantity, unitPrice: unitPrice)
            .validated(currency: currency, locale: locale)
    }
}
