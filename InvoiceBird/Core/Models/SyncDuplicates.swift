import Foundation
import InvoiceKit
import SwiftData

/// Two iPhones used on the free plan, then Premium turned on: their data merges through iCloud, and what both set
/// up is de-duplicated (DESIGN.md, iCloud sync): the business and identical tax rates. Every invoice and client
/// from both stays. Both iPhones pick the same ones to keep, so they never undo each other.
@MainActor
enum SyncDuplicates {
    /// Removes the duplicates and saves; true if anything was removed.
    static func remove(in context: ModelContext) throws -> Bool {
        let removedBusiness = try removeExtraBusinesses(in: context)
        let removedRates = try mergeIdenticalRates(in: context)
        guard removedBusiness || removedRates else { return false }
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

    /// Rates with the same name, percent and second part become the earliest made, which takes over their line
    /// items and default. It stays archived only if every copy was.
    private static func mergeIdenticalRates(in context: ModelContext) throws -> Bool {
        let rates = try context.fetch(FetchDescriptor<TaxRate>(sortBy: [SortDescriptor(\.createdAt)]))
        var removed = false
        for copies in Dictionary(grouping: rates, by: Identity.init).values where copies.count > 1 {
            let kept = copies[0]
            for extra in copies.dropFirst() {
                for line in extra.lineItems ?? [] {
                    line.taxRate = kept
                }
                for profile in extra.defaultFor ?? [] {
                    profile.defaultTaxRate = kept
                }
                context.delete(extra)
            }
            kept.isArchived = copies.allSatisfy(\.isArchived)
            removed = true
        }
        return removed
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
