import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The free plan's counter (DESIGN.md, Free and Premium: 2 new invoices a calendar month). Each new invoice's id
/// is recorded when it's saved, in every store (iCloud's key-value store and the Keychain), so deleting it never
/// gives the slot back and the count survives a reinstall.
@Observable
@MainActor
final class FreeInvoiceCounter {
    private(set) var count: FreeInvoiceCount
    @ObservationIgnored private let stores: [any FreeCountStore]
    @ObservationIgnored private let calendar: Calendar

    /// The calendar follows the iPhone's time zone as it changes while the app runs, as the rest of the app does.
    init(stores: [any FreeCountStore], calendar: Calendar = .autoupdatingCurrent) {
        self.stores = stores
        self.calendar = calendar
        count = Self.load(from: stores)
    }

    /// Counts a new invoice, once it's saved.
    func record(_ invoice: Invoice) {
        count.record(invoice.id, madeAt: invoice.createdAt, calendar: calendar)
        save()
    }

    /// New invoices made in `today`'s month: those recorded, and any in the store made this month.
    func used(in context: ModelContext, today: Date) -> Int {
        thisMonth(in: context, today: today).used(today: today, calendar: calendar)
    }

    /// New invoice and Duplicate ask first: Premium always can; the free plan can until this month's 2 are made.
    func allowsNewInvoice(in context: ModelContext, today: Date, isPremium: Bool) -> Bool {
        isPremium || thisMonth(in: context, today: today).allowsNew(today: today, calendar: calendar)
    }

    /// At launch: records the invoices already in the store from `today`'s month, so one made before the count
    /// was kept (or whose recording was lost) still counts once it's deleted.
    func recordInvoicesMadeThisMonth(in context: ModelContext, today: Date) {
        let all = thisMonth(in: context, today: today)
        guard all != count else { return }
        count = all
        save()
    }

    /// Another device changed the count in iCloud: merged in, and the union saved back everywhere.
    func storesChanged() {
        let merged = count.merged(with: Self.load(from: stores))
        guard merged != count else { return }
        count = merged
        save()
    }

    /// The recorded count, with the store's invoices made in `today`'s month added.
    private func thisMonth(in context: ModelContext, today: Date) -> FreeInvoiceCount {
        var all = count
        guard let month = calendar.dateInterval(of: .month, for: today) else { return all }
        let start = month.start
        let end = month.end
        let made = FetchDescriptor<Invoice>(predicate: #Predicate { $0.createdAt >= start && $0.createdAt < end })
        for invoice in (try? context.fetch(made)) ?? [] {
            all.record(invoice.id, madeAt: invoice.createdAt, calendar: calendar)
        }
        return all
    }

    /// Merged first with what the stores hold now, so a change another device made before this one heard about
    /// it is kept rather than written over.
    private func save() {
        count = count.merged(with: Self.load(from: stores))
        let data = count.data
        for store in stores {
            store.save(data)
        }
    }

    private static func load(from stores: [any FreeCountStore]) -> FreeInvoiceCount {
        stores.compactMap { $0.load().flatMap(FreeInvoiceCount.init(data:)) }
            .reduce(FreeInvoiceCount()) { $0.merged(with: $1) }
    }
}

extension FreeInvoiceCounter {
    /// The app's counter. In the test host (the scheme sets `INVOICE_BIRD_TESTS`) it's kept in memory, so tests
    /// never touch iCloud or the Keychain.
    static let shared: FreeInvoiceCounter = {
        if ProcessInfo.processInfo.environment["INVOICE_BIRD_TESTS"] != nil {
            return FreeInvoiceCounter(stores: [MemoryCountStore()])
        }
        return FreeInvoiceCounter(stores: [iCloud, KeychainCountStore.shared])
    }()

    private static let iCloud = UbiquitousCountStore()

    /// New invoice and Duplicate: whether one can be started now, or the Premium screen's limit version opens.
    func allowsNewInvoice(in context: ModelContext) -> Bool {
        allowsNewInvoice(in: context, today: .now, isPremium: Plan.isPremium)
    }

    /// At launch: merge in what other devices saved to iCloud, and keep doing so while the app runs.
    func followICloud() async {
        guard ProcessInfo.processInfo.environment["INVOICE_BIRD_TESTS"] == nil else { return }
        let changes = Self.iCloud.changes()
        storesChanged()
        for await _ in changes {
            storesChanged()
        }
    }
}
