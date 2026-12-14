import SwiftData

/// The free plan's monthly cap (DESIGN.md, Free and Premium: 2 new invoices a calendar month). New invoice and
/// Duplicate ask before starting one; past the cap, + opens the PremiumLimit screen instead.
enum FreeLimit {
    /// New invoices a calendar month on the free plan.
    static let invoicesPerMonth = 2

    /// Always true until phase 12 adds Premium and the counter.
    @MainActor
    static func allowsNewInvoice(in _: ModelContext) -> Bool {
        true
    }
}
