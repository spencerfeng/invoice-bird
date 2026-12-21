import Foundation
import InvoiceKit
import SwiftData

/// Saves setup's tax step: the user's own rates (never presets), the first as default, and whether prices include tax;
/// or not registered, so new invoices start with no tax.
///
/// Finishing again replaces the last run's rates rather than adding: rates made since this business are deleted if
/// unused (always, in setup) or archived. Older rates came from another iPhone via iCloud and are left; two devices
/// setting up before syncing are de-duplicated on merge (`SyncDuplicates`).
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
    /// A live rate setup saved for `profile`, made since the business was. Older ones came from iCloud and setup leaves
    /// them.
    func isFromSetup(of profile: BusinessProfile) -> Bool {
        !isArchived && createdAt >= profile.createdAt
    }
}
