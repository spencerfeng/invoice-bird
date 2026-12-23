import Foundation
import InvoiceKit
import SwiftData

extension InvoiceEditorModel {
    /// An Add Item chip: an earlier line, with the Amounts are and tax its price was charged under.
    struct RecentItem: Identifiable {
        let id = UUID()
        let name: String
        let description: String
        let unitPrice: Decimal
        let amountsAre: AmountsAre
        /// What its own invoice charges: the frozen parts once sent.
        let taxParts: TaxRateParts?
        private let pickedRate: TaxRate?

        /// The rate the new item gets; nil is no tax, also once it has been deleted.
        var taxRate: TaxRate? {
            pickedRate.unlessGone
        }

        /// The chip's words: the name, or the description without one.
        var title: String {
            ItemLabel(name: name, description: description).title
        }

        init(
            name: String = "",
            description: String,
            unitPrice: Decimal,
            amountsAre: AmountsAre = .exclusive,
            taxParts: TaxRateParts?,
            taxRate: TaxRate?,
        ) {
            self.name = name
            self.description = description
            self.unitPrice = unitPrice
            self.amountsAre = amountsAre
            self.taxParts = taxParts
            pickedRate = taxRate
        }

        /// The price a new item with `rate` converts from: its own when the tax is the same, else the one before tax.
        /// Tax inside the price comes out later, for the quantity, so a price under a cent isn't rounded away here.
        func typedPrice(for rate: TaxRate?) -> Line.TypedPrice {
            let percents = rate?.parts.percents ?? []
            guard percents != taxParts?.percents ?? [] else {
                return Line.TypedPrice(amount: unitPrice, amountsAre: amountsAre, percents: percents)
            }
            guard amountsAre == .inclusive, let taxParts else {
                return Line.TypedPrice(amount: unitPrice, amountsAre: .noTax, percents: percents)
            }
            return Line.TypedPrice(
                amount: unitPrice, amountsAre: .inclusive, percents: percents, replacedTax: taxParts,
            )
        }
    }

    /// The Add Item sheet's chips: the latest line for each name (or description without one) on earlier invoices,
    /// newest first.
    func recentItems(limit: Int = 3) -> [RecentItem] {
        // In each invoice's own line order, so lines from one invoice come out as they were arranged.
        let items = (try? context.fetch(FetchDescriptor<LineItem>(sortBy: [SortDescriptor(\.sortIndex)]))) ?? []
        // Not this invoice's own lines, and not a void invoice's: it was cancelled.
        let earlier = items.filter { item in
            guard let owner = item.invoice else { return false }
            return owner !== invoice && owner.voidedAt == nil
        }
        return RecentItems.pick(earlier, limit: limit, label: \.label) {
            $0.invoice?.updatedAt ?? .distantPast
        }
        .map { item in
            let mode = item.invoice?.amountsAre ?? amountsAre
            return RecentItem(
                name: item.name,
                description: item.itemDescription,
                unitPrice: item.unitPrice,
                amountsAre: mode,
                taxParts: item.taxParts,
                // An invoice without tax says nothing about the item's own, so it starts like a new item.
                taxRate: item.taxRate ?? (mode == .noTax ? defaultTaxRate : nil),
            )
        }
    }
}
