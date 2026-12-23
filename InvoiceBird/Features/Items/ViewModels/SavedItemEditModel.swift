import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The saved item sheet (✕ / ✓): name, description, rate, whether tax is inside it and which, as QuickBooks asks it.
/// Takes nothing from Settings but the default rate (decided with Spencer, 2026-12-23). Never touches an invoice.
@Observable
@MainActor
final class SavedItemEditModel {
    enum SaveError: Error, Equatable {
        case incomplete
    }

    var name: String
    var description: String
    var unitPrice: String
    /// Whether the price has the tax inside; never with No tax.
    var includesTax: Bool
    /// Nil is No tax, also once the picked rate has been deleted in the tax settings.
    var taxRate: TaxRate? {
        get { pickedRate.unlessGone }
        set {
            pickedRate = newValue
            if newValue == nil {
                includesTax = false
            }
        }
    }

    private var pickedRate: TaxRate?
    /// The rates to pick from: those not archived, and the item's own.
    private(set) var rates: [TaxRate]

    let isNew: Bool
    let settings: BusinessProfile
    let context: ModelContext
    private let item: SavedItem?
    private let opened: Opened
    private var priceFeedback = FieldFeedback<String>()
    private let currency: Currency?
    private let locale: Locale

    /// The price and tax as the sheet opened.
    private struct Opened {
        let price: Decimal?
        let rate: TaxRate?
        let includesTax: Bool
    }

    /// A new item when `item` is nil: the default rate, on top of the price.
    init(item: SavedItem?, settings: BusinessProfile, context: ModelContext, locale: Locale = .current) {
        self.item = item
        self.settings = settings
        self.context = context
        self.locale = locale
        isNew = item == nil
        currency = Currency(code: settings.currencyCode)
        // The list makes this again while the sheet of a deleted item closes; reading that item can crash.
        let item = item.flatMap { $0.isGone ? nil : $0 }
        name = item?.name ?? ""
        description = item?.itemDescription ?? ""
        unitPrice = item.map { ItemEditModel.text($0.unitPrice, locale: locale) } ?? ""
        let defaultRate = settings.liveDefaultRate
        let rate = item.map { $0.rate(default: defaultRate) } ?? defaultRate
        let includes = rate != nil && item?.amountsAre == .inclusive
        pickedRate = rate
        includesTax = includes
        opened = Opened(price: item?.unitPrice, rate: rate, includesTax: includes)
        rates = TaxRate.choices(TaxRate.live(in: context), keeping: [rate])
    }

    // MARK: Tax

    private var countryTax: CountryTax {
        CountryTax(countryCode: settings.countryCode)
    }

    /// The rate row's title.
    var taxWord: String {
        countryTax.taxWord
    }

    var includesTaxLabel: String {
        String(
            localized: "Price includes \(countryTax.taxWordInSentence)",
            comment: "A saved item's checkbox; the tax's name, such as GST",
        )
    }

    /// With No tax there's nothing to include.
    var canIncludeTax: Bool {
        taxRate != nil
    }

    var taxRateTitle: String {
        taxRate?.choiceLabel ?? String(localized: "No tax")
    }

    /// The tax settings closed: lists the rates as they are now.
    func refreshRates() {
        rates = TaxRate.choices(TaxRate.live(in: context), keeping: [opened.rate, taxRate])
        // The picked one may be gone, which is No tax.
        includesTax = includesTax && canIncludeTax
    }

    // MARK: Checks

    var currencySymbol: String {
        SettingsModel.symbol(for: settings.currencyCode, locale: locale)
    }

    var priceError: String? {
        priceFeedback.shown
    }

    func priceEdited() {
        priceFeedback.edited(problem: validation?.priceProblem?.message)
    }

    func leftPrice() {
        priceFeedback.left(problem: validation?.priceProblem?.message)
    }

    var canSave: Bool {
        validation?.line != nil
    }

    private var validation: LineItemInput.Validation? {
        currency.map {
            LineItemInput(name: name, description: description, quantity: "1", unitPrice: unitPrice)
                .validated(currency: $0, locale: locale)
        }
    }

    // MARK: Saving

    @discardableResult
    func save(now: Date = .now) throws -> SavedItem {
        guard let price = validation?.line?.unitPrice.amount else { throw SaveError.incomplete }
        // One deleted on another iPhone meanwhile is made again.
        let existing = storedItem
        let saved = existing ?? SavedItem(unitPrice: price, amountsAre: .noTax, taxRate: nil, createdAt: now)
        if existing == nil {
            context.insert(saved)
        }
        saved.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.itemDescription = description.trimmingCharacters(in: .whitespacesAndNewlines)
        saved.unitPrice = price
        if isNew || existing == nil || isPriceOrTaxChanged(price) {
            saved.taxRate = taxRate
            saved.amountsAre = includesTax && taxRate != nil ? .inclusive : .exclusive
        }
        try context.saveOrRollback()
        return saved
    }

    /// The item while it's still in the store. One iCloud deleted doesn't say so itself, and saving it
    /// would do nothing.
    private var storedItem: SavedItem? {
        guard let item, !item.isGone else { return nil }
        let id = item.persistentModelID
        let same = FetchDescriptor<SavedItem>(predicate: #Predicate { $0.persistentModelID == id })
        return (try? context.fetchCount(same)) == 0 ? nil : item
    }

    /// Until then an item keeps what was stored, so one whose tax was never said still follows the default rate.
    private func isPriceOrTaxChanged(_ price: Decimal) -> Bool {
        price != opened.price || taxRate !== opened.rate.unlessGone || includesTax != opened.includesTax
    }

    func delete() throws {
        guard let item, !item.isGone else { return }
        context.delete(item)
        try context.saveOrRollback()
    }
}
