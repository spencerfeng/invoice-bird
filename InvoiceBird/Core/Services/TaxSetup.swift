import Foundation
import InvoiceKit
import SwiftData

/// Saves the setup's tax step: the user's own rates (never presets), the first as the default, and whether
/// prices usually include tax; or "not registered", so new invoices start with No tax.
///
/// Finishing setup again (going back, or a retry) replaces what the last run saved rather than adding to it:
/// the rates made since this business was are removed first, deleted when unused (always, during setup) and
/// archived otherwise. Older rates came from iCloud with another iPhone's business and are left alone. Two devices
/// running setup before syncing can still both save rates; they're de-duplicated once they merge (`SyncDuplicates`).
enum TaxSetup {
    @MainActor
    static func apply(_ result: TaxSetupInput.Result, to profile: BusinessProfile, in context: ModelContext) throws {
        for rate in try context.fetch(FetchDescriptor<TaxRate>()) where rate.isFromSetup(of: profile) {
            _ = try rate.remove(from: context)
        }
        switch result {
        case .notRegistered:
            profile.notRegistered = true
        case let .rates(rates, amountsAre):
            let now = Date.now
            let saved = rates.enumerated().map { index, parts in
                let rate = TaxRate(parts)
                // A millisecond apart, so the rates list in the order they were typed.
                rate.createdAt = now.addingTimeInterval(Double(index) / 1000)
                context.insert(rate)
                return rate
            }
            profile.notRegistered = false
            profile.defaultAmountsAre = amountsAre
            profile.defaultTaxRate = saved.first
        }
        try context.save()
    }
}

extension TaxRate {
    /// One of the rates setup saved for `profile`: live and made since the business was. Older ones came from
    /// iCloud with another iPhone's business, and setup never touches them.
    func isFromSetup(of profile: BusinessProfile) -> Bool {
        !isArchived && createdAt >= profile.createdAt
    }
}
