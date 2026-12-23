import Foundation
import InvoiceKit
import SwiftData

extension SchemaV3 {
    /// An item to use again (Settings › Items). Its own copy: invoices never change it, nor it them.
    @Model
    final class SavedItem {
        /// Empty on one that goes by its description, as on ``LineItem``.
        var name: String = ""
        var itemDescription: String = ""
        var unitPrice: Decimal = 0
        /// How `unitPrice` is written. No tax without a rate means its tax was never said: see ``isTaxUnsaid``.
        var amountsAre: AmountsAre = AmountsAre.exclusive // swiftlint:disable:this redundant_type_annotation
        var taxRate: TaxRate?
        var createdAt: Date = Date.now // swiftlint:disable:this redundant_type_annotation
        /// When it was last on a newly added line, or made; the Add Item chips are the latest.
        var lastUsedAt: Date = Date.now // swiftlint:disable:this redundant_type_annotation

        init(
            name: String = "",
            itemDescription: String = "",
            unitPrice: Decimal,
            amountsAre: AmountsAre = .exclusive,
            taxRate: TaxRate?,
            createdAt: Date = .now,
        ) {
            self.name = name
            self.itemDescription = itemDescription
            self.unitPrice = unitPrice
            self.amountsAre = amountsAre
            self.taxRate = taxRate
            self.createdAt = createdAt
            lastUsedAt = createdAt
        }
    }
}

typealias SavedItem = SchemaV3.SavedItem

extension SavedItem {
    /// Deleted, here or on another iPhone: reading anything else on it can crash.
    var isGone: Bool {
        isDeleted || modelContext == nil
    }

    /// The name and description as they're shown.
    var label: ItemLabel {
        ItemLabel(name: name, description: itemDescription)
    }

    /// Its tax was never chosen: autosaved from a No tax invoice, which hides it, or with no rates to pick from.
    var isTaxUnsaid: Bool {
        amountsAre == .noTax && taxRate.unlessGone == nil
    }

    /// The rate it charges, archived ones too; nil is no tax. One whose tax was never said goes by the default rate.
    func rate(default defaultRate: TaxRate?) -> TaxRate? {
        isTaxUnsaid ? defaultRate.unlessGone : taxRate.unlessGone
    }

    /// The price an invoice's item with `rate` converts from: its own when the tax is the same, else the one before
    /// tax. Tax inside the price comes out later, for the quantity, so a price under a cent isn't rounded away here.
    func typedPrice(for rate: TaxRate?) -> InvoiceEditorModel.Line.TypedPrice {
        let percents = rate?.parts.percents ?? []
        let ownTax = taxRate.unlessGone?.parts
        guard percents != ownTax?.percents ?? [] else {
            return .init(amount: unitPrice, amountsAre: amountsAre, percents: percents)
        }
        guard amountsAre == .inclusive, let ownTax else {
            return .init(amount: unitPrice, amountsAre: .noTax, percents: percents)
        }
        return .init(amount: unitPrice, amountsAre: .inclusive, percents: percents, replacedTax: ownTax)
    }

    /// Every saved item, A to Z by title as the iPhone sorts names.
    static func all(in context: ModelContext) -> [SavedItem] {
        sorted((try? context.fetch(FetchDescriptor<SavedItem>())) ?? [])
    }

    static func sorted(_ items: [SavedItem]) -> [SavedItem] {
        // Each title is read once: reading it in every comparison took most of the time with 2,000 items.
        items.filter { !$0.isGone }.map { (item: $0, title: $0.label.title) }.sorted {
            let order = $0.title.localizedStandardCompare($1.title)
            return order == .orderedSame ? $0.item.createdAt < $1.item.createdAt : order == .orderedAscending
        }
        .map(\.item)
    }
}
