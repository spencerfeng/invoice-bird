import Foundation
import InvoiceKit
import SwiftData

/// The saved list (Settings › Items) as the editor uses it: offered in the Add Item sheet, added to by ✓.
extension InvoiceEditorModel {
    var savedItems: [SavedItem] {
        SavedItem.all(in: context)
    }

    /// Part of ``save(now:)``, so a discarded invoice saves no item. Only lines added in this edit count, not ones the
    /// invoice (or the one it duplicates) already had. One already saved under the same title just counts as used; it
    /// never changes.
    func saveNewItems(now: Date) {
        var saved = Dictionary(grouping: savedItems, by: \.label.key)
        for line in lines where !startingLines.contains(line.id) {
            let key = line.label.key
            guard !key.isEmpty else { continue }
            if let known = saved[key] {
                for item in known {
                    item.lastUsedAt = now
                }
            } else if settings.autosavesItems {
                let isUnsaid = isTaxUnsaid(line)
                // An invoice without tax can't tell picked as No tax from never said, so the first is saved as before
                // tax.
                let isPickedNoTax = !isUnsaid && amountsAre == .noTax && line.taxRate == nil
                let item = SavedItem(
                    name: line.name,
                    itemDescription: line.description,
                    unitPrice: line.unitPrice,
                    amountsAre: isUnsaid ? .noTax : isPickedNoTax ? .exclusive : amountsAre,
                    taxRate: isUnsaid ? nil : line.taxRate,
                    createdAt: now,
                )
                context.insert(item)
                saved[key] = [item]
            }
        }
    }

    /// On a No tax invoice the default rate comes along unseen; any other was picked, or came with a saved item. On an
    /// exclusive one there was no rate to pick. An inclusive price can't be unsaid: the rate would later go on top.
    private func isTaxUnsaid(_ line: Line) -> Bool {
        guard !line.saysTax else { return false }
        return switch amountsAre {
        case .noTax: line.taxRate == nil || line.taxRate === defaultTaxRate
        case .exclusive: line.taxRate == nil
        case .inclusive: false
        }
    }
}
