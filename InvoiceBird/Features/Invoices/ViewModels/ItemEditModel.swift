import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The item sheet (board ItemEdit, ✕ / ✓): name, description, quantity, rate and tax, with amounts worked out as you
/// type. The invoice changes only on ✓.
@Observable
@MainActor
final class ItemEditModel {
    var name = ""
    /// The name a saved item just filled in, which needs no suggestions until it's edited.
    private var filledName: String?
    var description = ""
    var quantity = "1" {
        didSet { updateConvertedPrice() }
    }

    var unitPrice = "" {
        didSet {
            // Edited here, so this is now the typed price, whatever is typed next.
            if unitPrice != convertedPrice {
                typedPrice = nil
            }
        }
    }

    private var pickedRate: TaxRate?
    /// The rate the sheet opened with or the user picked, never one a saved item set.
    private var ownRate: TaxRate?
    private let sentTax: InvoiceEditorModel.Line.SentTax?
    private var keepsSentTax = false
    /// See ``InvoiceEditorModel/Line/saysTax``.
    private var saysTax: Bool

    let isNew: Bool
    private var quantityFeedback = FieldFeedback<String>()
    private var priceFeedback = FieldFeedback<String>()
    private var listedRates: [TaxRate]
    /// The rate the line came with, listed even when archived.
    private let originalRate: TaxRate?
    /// The price as typed, the line's or a saved item's, while the sheet shows one converted from it.
    private var typedPrice: InvoiceEditorModel.Line.TypedPrice?
    /// The rate `typedPrice` goes with: the line's, or a saved item's.
    private var typedPriceRate: TaxRate?
    /// The last converted (or opened) price the sheet put in the field, to tell when it's edited.
    private var convertedPrice = ""
    private let lineID: InvoiceEditorModel.Line.ID?
    let amountsAre: AmountsAre
    private let defaultRate: TaxRate?
    /// To pick from on a new item, latest used first.
    private let savedItems: [SavedItem]
    private let currency: Currency
    private let locale: Locale

    /// A new item when `line` is nil; its rate starts as the default rate.
    init(
        line: InvoiceEditorModel.Line?,
        rates: [TaxRate],
        defaultRate: TaxRate?,
        savedItems: [SavedItem] = [],
        amountsAre: AmountsAre,
        currency: Currency,
        locale: Locale = .current,
    ) {
        originalRate = line?.taxRate
        sentTax = line?.sentTax
        listedRates = TaxRate.choices(rates, keeping: [line?.taxRate, line?.sentTax?.rate])
        self.amountsAre = amountsAre
        self.defaultRate = defaultRate
        saysTax = line?.saysTax ?? false
        self.savedItems = line == nil ? savedItems.sorted { $0.lastUsedAt > $1.lastUsedAt } : []
        self.currency = currency
        self.locale = locale
        isNew = line == nil
        lineID = line?.id
        pickedRate = defaultRate
        ownRate = defaultRate
        guard let line else { return }
        name = line.name
        description = line.description
        quantity = Self.text(line.quantity, locale: locale)
        unitPrice = Self.text(line.unitPrice, locale: locale)
        convertedPrice = unitPrice
        pickedRate = line.taxRate
        ownRate = line.taxRate
        keepsSentTax = line.keepsSentTax
        typedPrice = line.typedPrice
        typedPriceRate = line.taxRate
    }

    /// The typed price behind a converted one, while the line's tax is the one it was converted with.
    private var keptTypedPrice: InvoiceEditorModel.Line.TypedPrice? {
        guard let typedPrice, taxRate === typedPriceRate, typedPrice.holds(for: taxParts) else { return nil }
        return typedPrice
    }

    /// A converted price depends on the quantity (its decimals), so it's worked out again from the typed one when the
    /// quantity changes, or the tax it goes with comes back. An unfinished quantity leaves it as it is.
    private func updateConvertedPrice() {
        guard
            let typedPrice = keptTypedPrice, validation.quantityProblem == nil,
            let count = typedQuantity else { return }
        let price = typedPrice.converted(to: amountsAre, quantity: count, tax: taxParts, currency: currency)
        convertedPrice = Self.text(price, locale: locale)
        unitPrice = convertedPrice
    }

    /// Nil is no tax, also once the picked rate has been deleted in the tax settings.
    var taxRate: TaxRate? {
        get { pickedRate.unlessGone }
        set {
            // While the two are the same they share a row, and picking it keeps the sent tax if the rate changes later.
            let isSentRate = newValue != nil && newValue === sentTax?.rate && sentTax?.isChanged == false
            pick(newValue, keepingSentTax: isSentRate)
        }
    }

    func pickSentTax() {
        pick(sentTax?.rate, keepingSentTax: true)
    }

    private func pick(_ rate: TaxRate?, keepingSentTax: Bool) {
        pickedRate = rate
        ownRate = rate
        keepsSentTax = keepingSentTax
        updateConvertedPrice()
    }

    /// The tax the item charges: as sent, or the picked rate as it is now.
    private var taxParts: TaxRateParts? {
        keepsSentTax ? sentTax?.parts : taxRate?.parts
    }

    /// The row for the tax the item was sent with; nil when its rate still says the same.
    var sentTaxLabel: String? {
        guard let sentTax, sentTax.isChanged else { return nil }
        return String(localized: "\(sentTax.parts.lineLabel) (as sent)")
    }

    var isSentTaxPicked: Bool {
        keepsSentTax && sentTaxLabel != nil
    }

    /// Whether `rate`'s row (nil is no tax) has the tick.
    func isPicked(_ rate: TaxRate?) -> Bool {
        !isSentTaxPicked && taxRate === rate
    }

    /// The rates to pick from: those not archived, then any archived one this line came with or has picked. The sent
    /// tax's row stands in for its own rate once that is both changed and archived, unless that rate is picked.
    var rates: [TaxRate] {
        listedRates.filter { rate in
            guard !rate.isGone else { return false }
            let isReplaced = rate.isArchived && rate === sentTax?.rate && sentTaxLabel != nil
            return !isReplaced || isPicked(rate)
        }
    }

    /// The tax settings closed: lists the rates as they are now. What was typed and picked stays.
    func refresh(rates: [TaxRate]) {
        listedRates = TaxRate.choices(rates, keeping: [originalRate, sentTax?.rate, taxRate, ownRate])
        pickedRate = taxRate
    }

    /// A number as typed: the iPhone's decimal separator, no grouping (Indian "1,50,000" or Swiss "1'234'567" are hard
    /// to edit), no trailing zeros.
    static func text(_ value: Decimal, locale: Locale) -> String {
        value.formatted(.number.locale(locale).grouping(.never))
    }

    /// Says the amount is before tax, unless the item or invoice has none.
    var netLabel: String {
        amountsAre == .noTax || taxParts == nil ? String(localized: "Amount") : String(localized: "Amount (excl. tax)")
    }

    /// The symbol in front of the Rate field: "$" for Australian dollars on an Australian iPhone.
    var currencySymbol: String {
        var components = Locale.Components(locale: locale)
        components.currency = Locale.Currency(currency.code)
        return Locale(components: components).currencySymbol ?? currency.code
    }

    /// The tax card shows whenever the invoice charges tax, even with no rates yet.
    var showsTaxRates: Bool {
        amountsAre != .noTax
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

    /// The amounts card at the bottom: net, tax and line total.
    struct Amounts: Equatable {
        let net: String
        /// The rate's name; nil when the item or invoice has no tax.
        let taxLabel: String?
        let tax: String
        let total: String
    }

    /// Nil until the quantity and price make sense.
    var amounts: Amounts? {
        guard let line = validation.numbers else { return nil }
        let parts = amountsAre == .noTax ? nil : taxParts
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
        validation.priceProblem?.message
    }

    // MARK: Saved items

    /// A saved item as the suggestions list it.
    struct Suggestion: Identifiable {
        let item: SavedItem
        let title: String
        let detail: String?
        /// What this invoice will get, not the saved price.
        let price: String

        var id: PersistentIdentifier {
            item.persistentModelID
        }

        /// For VoiceOver: the description as well, which the row has no room for.
        var spokenLabel: String {
            [title, detail, price].compactMap(\.self).joined(separator: ", ")
        }
    }

    /// The chips: the last three used, while there's no name.
    var recentItems: [SavedItem] {
        guard name.nilIfBlank == nil else { return [] }
        return RecentItems.pick(savedItems.filter { !$0.isGone }, limit: 3, label: \.label, usedAt: \.lastUsedAt)
    }

    /// Saved items matching the name as it's typed.
    var suggestions: [Suggestion] {
        guard name != filledName else { return [] }
        return ItemSearch.suggestions(savedItems.filter { !$0.isGone }, typed: name, limit: 6, label: \.label).map {
            let price = Money(filled(from: $0).price, currency: currency)
            return Suggestion(
                item: $0, title: $0.label.title, detail: $0.label.detail, price: price.priceText(locale: locale),
            )
        }
    }

    /// The tax and price one of `item` gets here. If its rate is archived, the sheet's own is used. The price is
    /// converted from the item's Amounts are (and tax, when that differs).
    private func filled(
        from item: SavedItem
    ) -> (rate: TaxRate?, typed: InvoiceEditorModel.Line.TypedPrice, price: Decimal) {
        let itemRate = item.rate(default: defaultRate)
        let isAvailable = itemRate == nil || rates.contains { $0 === itemRate }
        let rate = isAvailable ? itemRate : ownRate.unlessGone
        let typed = item.typedPrice(for: rate)
        let price = typed.converted(to: amountsAre, quantity: 1, tax: rate?.parts, currency: currency)
        return (rate, typed, price)
    }

    /// A chip or suggestion fills in its name, description, tax and price, quantity back to one.
    func use(_ item: SavedItem) {
        guard !item.isGone else { return }
        // The last price's, which the quantity and tax set here must not bring back.
        typedPrice = nil
        let (rate, typed, price) = filled(from: item)
        name = item.name
        filledName = item.name
        description = item.itemDescription
        quantity = Self.text(1, locale: locale)
        pickedRate = rate
        saysTax = !item.isTaxUnsaid
        keepsSentTax = false
        convertedPrice = Self.text(price, locale: locale)
        unitPrice = convertedPrice
        typedPrice = typed.isShown(in: amountsAre) ? nil : typed
        typedPriceRate = rate
        quantityEdited()
        priceEdited()
    }

    /// The line for the invoice, or nil while something is missing or wrong.
    func makeLine() -> InvoiceEditorModel.Line? {
        guard let line = validation.line else { return nil }
        var edited = InvoiceEditorModel.Line(
            id: lineID ?? UUID(),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            description: description.trimmingCharacters(in: .whitespacesAndNewlines),
            quantity: line.quantity,
            unitPrice: line.unitPrice.amount,
            taxRate: taxRate,
        )
        edited.typedPrice = keptTypedPrice
        edited.saysTax = saysTax || (showsTaxRates && !(taxRate == nil && rates.isEmpty))
        edited.sentTax = sentTax
        edited.keepsSentTax = keepsSentTax
        return edited
    }

    private var validation: LineItemInput.Validation {
        LineItemInput(name: name, description: description, quantity: quantity, unitPrice: unitPrice)
            .validated(currency: currency, locale: locale)
    }
}

extension LineItemInput.PriceProblem {
    /// The message under a Rate field.
    var message: String {
        switch self {
        case .notANumber: String(localized: "Enter a number, like 95.")
        case .negative: String(localized: "Enter a rate of 0 or more.")
        case .tooManyDecimals: String(localized: "Use up to 4 decimals.")
        }
    }
}
