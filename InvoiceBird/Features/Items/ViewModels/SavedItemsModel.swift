import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Settings › Items: the saved items A to Z, searched by name and description, and the autosave switch.
@Observable
@MainActor
final class SavedItemsModel {
    struct Row: Identifiable {
        let item: SavedItem
        let title: String
        let detail: String?
        let price: String
        /// How the price stands with tax.
        let tax: String

        var id: PersistentIdentifier {
            item.persistentModelID
        }
    }

    let settings: BusinessProfile
    let context: ModelContext
    private let locale: Locale

    init(settings: BusinessProfile, context: ModelContext, locale: Locale = .current) {
        self.settings = settings
        self.context = context
        self.locale = locale
    }

    /// `items` come from the screen's query, so the list follows changes made anywhere.
    func rows(_ items: [SavedItem], search: String) -> [Row] {
        ItemSearch.filter(SavedItem.sorted(items), query: search, label: \.label).map { item in
            Row(
                item: item,
                title: item.label.title,
                detail: item.label.detail,
                price: priceText(item.unitPrice),
                tax: taxText(item),
            )
        }
    }

    private func priceText(_ price: Decimal) -> String {
        guard let currency = Currency(code: settings.currencyCode) else {
            return ItemEditModel.text(price, locale: locale)
        }
        return Money(price, currency: currency).priceText(locale: locale)
    }

    private func taxText(_ item: SavedItem) -> String {
        guard let rate = item.rate(default: settings.liveDefaultRate) else { return String(localized: "No tax") }
        // Nothing is included at 0%.
        guard item.amountsAre == .inclusive, rate.parts.combinedPercent > 0 else { return rate.choiceLabel }
        return String(
            localized: "incl. \(rate.choiceLabel)",
            comment: "A saved item's price includes this tax: GST 10%",
        )
    }

    /// Saved at once, like Settings' other switches.
    func setAutosaves(_ autosaves: Bool) throws {
        settings.autosavesItems = autosaves
        try context.saveOrRollback()
    }
}
