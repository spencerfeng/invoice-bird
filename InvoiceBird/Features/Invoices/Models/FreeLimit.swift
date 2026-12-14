import Foundation
import SwiftData

/// The free plan's monthly cap (DESIGN.md, Free and Premium: 2 new invoices a calendar month). New invoice and
/// Duplicate ask before starting one; past the cap, + opens the PremiumLimit screen instead.
enum FreeLimit {
    /// New invoices a calendar month on the free plan.
    static let invoicesPerMonth = 2

    /// New invoices made this calendar month. Until phase 12's counter (kept by invoice id, so deleting one
    /// doesn't give it back), it counts the invoices there are.
    @MainActor
    static func used(in context: ModelContext, today: Date, calendar: Calendar) -> Int {
        guard let month = calendar.dateInterval(of: .month, for: today) else { return 0 }
        let start = month.start
        let end = month.end
        let thisMonth = FetchDescriptor<Invoice>(predicate: #Predicate { $0.createdAt >= start && $0.createdAt < end })
        return (try? context.fetchCount(thisMonth)) ?? 0
    }

    /// Always true until phase 12 adds Premium and the counter.
    @MainActor
    static func allowsNewInvoice(in _: ModelContext) -> Bool {
        true
    }
}
