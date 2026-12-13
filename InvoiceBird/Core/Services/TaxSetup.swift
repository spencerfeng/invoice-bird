import Foundation
import InvoiceKit
import SwiftData

/// Saves the setup's tax step: the user's own rates (never presets), the first as the default, and whether
/// prices usually include tax; or "not registered", so new invoices start with No tax.
///
/// Finishing setup again (going back, or a retry) replaces what the last run saved rather than adding to it:
/// existing rates are removed first, deleted when unused (always, during setup) and archived otherwise.
/// Two devices running setup before syncing can still both save rates; phase 12 de-duplicates them.
enum TaxSetup {
    @MainActor
    static func apply(_ result: TaxSetupInput.Result, to profile: BusinessProfile, in context: ModelContext) throws {
        for rate in try context.fetch(FetchDescriptor<TaxRate>()) where !rate.isArchived {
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
