import Foundation
import InvoiceKit
import SwiftData

/// After two free iPhones turn on Premium their data merges, and the business, identical rates and identical saved
/// items are de-duplicated (DESIGN.md, iCloud sync); every invoice and client stays. Both iPhones keep the same ones,
/// so they never undo each other.
@MainActor
enum SyncDuplicates {
    /// Removes the duplicates and saves; true if anything was removed.
    static func remove(in context: ModelContext) throws -> Bool {
        let removedBusiness = try removeExtraBusinesses(in: context)
        let removedRates = try mergeIdenticalRates(in: context)
        // After the rates, so copies whose rates have just become one match.
        let removedItems = try mergeIdenticalSavedItems(in: context)
        guard removedBusiness || removedRates || removedItems else { return false }
        try context.save()
        return true
    }

    /// Keeps the business set up first (``BusinessProfile/isKept(over:)``), the one every screen already uses.
    private static func removeExtraBusinesses(in context: ModelContext) throws -> Bool {
        guard let kept = try BusinessProfile.current(in: context) else { return false }
        let extras = try context.fetch(FetchDescriptor<BusinessProfile>()).filter { $0 !== kept }
        for extra in extras {
            context.delete(extra)
        }
        return !extras.isEmpty
    }

    /// Rates with the same name, percent and second part merge into the earliest, which takes their lines, saved items
    /// and default. It stays archived only if every copy was. Ones made at the same moment all stay: see
    /// ``later(_:than:by:)``.
    private static func mergeIdenticalRates(in context: ModelContext) throws -> Bool {
        let rates = try context.fetch(FetchDescriptor<TaxRate>(sortBy: [SortDescriptor(\.createdAt)]))
        var removed = false
        for copies in Dictionary(grouping: rates, by: Identity.init).values where copies.count > 1 {
            let kept = copies[0]
            let extras = later(copies, than: kept, by: \.createdAt)
            guard !extras.isEmpty else { continue }
            for extra in extras {
                for line in extra.lineItems ?? [] {
                    line.taxRate = kept
                }
                for item in extra.savedItems ?? [] {
                    item.taxRate = kept
                }
                for profile in extra.defaultFor ?? [] {
                    profile.defaultTaxRate = kept
                }
                context.delete(extra)
            }
            kept.isArchived = kept.isArchived && extras.allSatisfy(\.isArchived)
            removed = true
        }
        return removed
    }

    /// The copies safe to delete. Not ones made at the same moment as `kept` (an iPhone set up from another's backup):
    /// nothing says which is the earliest, so each iPhone could delete the one the other keeps.
    private static func later<Copy>(_ copies: [Copy], than kept: Copy, by made: KeyPath<Copy, Date>) -> [Copy] {
        // A second's leeway, in case iCloud rounds dates.
        copies.filter { $0[keyPath: made].timeIntervalSince(kept[keyPath: made]) >= 1 }
    }

    /// Saved items alike in everything but their dates merge into the earliest, which takes the latest use. Ones that
    /// differ at all, even only in price, both stay.
    private static func mergeIdenticalSavedItems(in context: ModelContext) throws -> Bool {
        let items = try context.fetch(FetchDescriptor<SavedItem>(sortBy: [SortDescriptor(\.createdAt)]))
        var removed = false
        for copies in Dictionary(grouping: items, by: ItemIdentity.init).values where copies.count > 1 {
            let kept = copies[0]
            let extras = later(copies, than: kept, by: \.createdAt)
            guard !extras.isEmpty else { continue }
            kept.lastUsedAt = copies.map(\.lastUsedAt).max() ?? kept.lastUsedAt
            extras.forEach(context.delete)
            removed = true
        }
        return removed
    }

    /// What makes two saved items the same item.
    private struct ItemIdentity: Hashable {
        let name: String
        let description: String
        let unitPrice: Decimal
        let amountsAre: AmountsAre
        let taxRate: PersistentIdentifier?

        init(_ item: SavedItem) {
            name = item.name
            description = item.itemDescription
            unitPrice = item.unitPrice
            amountsAre = item.amountsAre
            taxRate = item.taxRate?.persistentModelID
        }
    }

    /// What makes two rates the same rate.
    private struct Identity: Hashable {
        let name: String
        let percent: Decimal
        let secondPart: TaxComponent?

        init(_ rate: TaxRate) {
            name = rate.name
            percent = rate.percent
            secondPart = rate.secondPart
        }
    }
}
