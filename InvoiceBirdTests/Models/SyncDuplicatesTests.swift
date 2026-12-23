import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Two free iPhones turning on Premium merge through iCloud, and what both set up is de-duplicated (DESIGN.md, iCloud
/// sync). Both keep the same one.
@MainActor
struct SyncDuplicatesTests {
    private func business(
        _ name: String,
        createdOn created: Date,
        finished: Bool = true,
        in store: ModelContainer,
    ) -> BusinessProfile {
        let profile = BusinessProfile(name: name)
        profile.createdAt = created
        profile.setupFinishedAt = finished ? created : nil
        store.mainContext.insert(profile)
        return profile
    }

    @Test func `of two businesses, the one set up first is kept`() throws {
        let store = try emptyStore()
        _ = business("Second phone", createdOn: day(2026, 12, 10), in: store)
        _ = business("First phone", createdOn: day(2026, 12, 1), in: store)

        #expect(try SyncDuplicates.remove(in: store.mainContext))
        let left = try store.mainContext.fetch(FetchDescriptor<BusinessProfile>())
        #expect(left.map(\.name) == ["First phone"])
    }

    @Test func `a business whose setup finished is kept over one started earlier but never finished`() throws {
        let store = try emptyStore()
        _ = business("Half set up", createdOn: day(2026, 12, 1), finished: false, in: store)
        _ = business("Set up", createdOn: day(2026, 12, 10), in: store)

        #expect(try SyncDuplicates.remove(in: store.mainContext))
        let left = try store.mainContext.fetch(FetchDescriptor<BusinessProfile>())
        #expect(left.map(\.name) == ["Set up"])
    }

    @Test func `until they're tidied, every screen uses the business that will be kept`() throws {
        let store = try emptyStore()
        _ = business("Half set up", createdOn: day(2026, 12, 1), finished: false, in: store)
        _ = business("Second phone", createdOn: day(2026, 12, 10), in: store)
        _ = business("First phone", createdOn: day(2026, 12, 5), in: store)

        #expect(try BusinessProfile.current(in: store.mainContext)?.name == "First phone")
        let queried = try store.mainContext.fetch(FetchDescriptor<BusinessProfile>())
        #expect(queried.current?.name == "First phone", "screens reading a query pick the same one")
    }

    private func rate(_ name: String, _ percent: String, createdOn created: Date, in store: ModelContainer) -> TaxRate {
        let rate = TaxRate(name: name, percent: dec(percent))
        rate.createdAt = created
        store.mainContext.insert(rate)
        return rate
    }

    @Test func `identical tax rates become one, which takes over their line items and default`() throws {
        let store = try emptyStore()
        let first = rate("GST", "10", createdOn: day(2026, 12, 1), in: store)
        first.isArchived = true
        let second = rate("GST", "10", createdOn: day(2026, 12, 10), in: store)
        let line = LineItem(itemDescription: "Design", quantity: 1, unitPrice: 100, taxRate: second)
        store.mainContext.insert(line)
        let profile = business("Shop", createdOn: day(2026, 12, 1), in: store)
        profile.defaultTaxRate = second

        #expect(try SyncDuplicates.remove(in: store.mainContext))
        let left = try store.mainContext.fetch(FetchDescriptor<TaxRate>())
        #expect(left.count == 1)
        #expect(left.first === first)
        #expect(line.taxRate === first)
        #expect(profile.defaultTaxRate === first)
        #expect(first.isArchived == false, "one copy was still in use")
    }

    /// As after moving to a new iPhone from a backup: each iPhone could keep a different one and lose both.
    @Test(arguments: [0, 0.4]) func `identical rates made at the same moment both stay and keep what uses them`(
        apart: Double
    ) throws {
        let store = try emptyStore()
        let made = day(2026, 12, 1)
        let first = rate("GST", "10", createdOn: made, in: store)
        let second = rate("GST", "10", createdOn: made.addingTimeInterval(apart), in: store)
        let lines = [first, second]
            .map { LineItem(itemDescription: "Design", quantity: 1, unitPrice: 100, taxRate: $0) }
        lines.forEach(store.mainContext.insert)
        let profile = business("Shop", createdOn: made, in: store)
        profile.defaultTaxRate = second

        #expect(try SyncDuplicates.remove(in: store.mainContext) == false)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<TaxRate>()) == 2)
        #expect(lines[0].taxRate === first)
        #expect(lines[1].taxRate === second)
        #expect(profile.defaultTaxRate === second)

        let later = rate("GST", "10", createdOn: day(2026, 12, 10), in: store)
        lines[0].taxRate = later
        #expect(try SyncDuplicates.remove(in: store.mainContext), "a later copy still goes")
        #expect(try store.mainContext.fetchCount(FetchDescriptor<TaxRate>()) == 2)
        #expect(lines[0].taxRate === first || lines[0].taxRate === second)
        #expect(profile.defaultTaxRate === second)
    }

    @Test func `rates that differ in name, percent or second part all stay, and nothing is saved`() throws {
        let store = try emptyStore()
        _ = rate("GST", "10", createdOn: day(2026, 12, 1), in: store)
        _ = rate("GST", "15", createdOn: day(2026, 12, 1), in: store)
        _ = rate("VAT", "10", createdOn: day(2026, 12, 1), in: store)
        let withQST = rate("GST", "10", createdOn: day(2026, 12, 1), in: store)
        withQST.secondPart = TaxComponent(name: "QST", percent: dec("9.975"))
        _ = business("Shop", createdOn: day(2026, 12, 1), in: store)

        #expect(try SyncDuplicates.remove(in: store.mainContext) == false)
        #expect(try store.mainContext.fetchCount(FetchDescriptor<TaxRate>()) == 4)
        #expect(store.mainContext.hasChanges, "what the test made is still unsaved")
    }

    @Test func `merged rates take their saved items along, and items that then match become the earliest`() throws {
        let store = try emptyStore()
        let first = rate("GST", "10", createdOn: day(2026, 12, 1), in: store)
        let second = rate("GST", "10", createdOn: day(2026, 12, 10), in: store)
        // Inserted latest first, as the other iPhone has them.
        let later = savedItem("Hosting", description: "One year", 240, rate: second, on: day(2026, 12, 10), in: store)
        let earlier = savedItem("Hosting", description: "One year", 240, rate: first, on: day(2026, 12, 2), in: store)
        let logo = savedItem("Logo", 500, rate: second, on: day(2026, 12, 11), in: store)
        later.lastUsedAt = day(2026, 12, 12)

        #expect(try SyncDuplicates.remove(in: store.mainContext))

        let left = SavedItem.all(in: store.mainContext)
        #expect(left.map(\.name) == ["Hosting", "Logo"])
        #expect(left.first === earlier)
        #expect(earlier.lastUsedAt == day(2026, 12, 12))
        #expect(earlier.taxRate === first)
        #expect(logo.taxRate === first)
        #expect(try SyncDuplicates.remove(in: store.mainContext) == false, "nothing left to do")
    }

    /// As after moving to a new iPhone from a backup: neither copy is the earliest, so the two iPhones could each keep
    /// a different one and lose both.
    @Test(arguments: [0, 0.4]) func `identical saved items made at the same moment both stay`(apart: Double) throws {
        let store = try emptyStore()
        let made = day(2026, 12, 1)
        let first = savedItem("Hosting", 240, on: made, in: store)
        let second = savedItem("Hosting", 240, on: made.addingTimeInterval(apart), in: store)
        second.lastUsedAt = day(2026, 12, 9)
        #expect(try SyncDuplicates.remove(in: store.mainContext) == false)
        #expect(SavedItem.all(in: store.mainContext).count == 2)
        #expect(first.lastUsedAt == made)

        savedItem("Hosting", 240, on: day(2026, 12, 10), in: store)
        #expect(try SyncDuplicates.remove(in: store.mainContext), "a later copy still goes")
        #expect(SavedItem.all(in: store.mainContext).map(\.createdAt).max() == second.createdAt)
    }

    @Test func `saved items keep their own of two rates made at the same moment`() throws {
        let store = try emptyStore()
        let rates = [1, 2].map { _ in rate("GST", "10", createdOn: day(2026, 12, 1), in: store) }
        let items = zip(["Hosting", "Logo"], rates).map { savedItem($0, 100, rate: $1, in: store) }
        #expect(try SyncDuplicates.remove(in: store.mainContext) == false)
        #expect(items[0].taxRate === rates[0])
        #expect(items[1].taxRate === rates[1])
    }

    @Test func `saved items that differ in anything all stay`() throws {
        let store = try emptyStore()
        let gst = rate("GST", "10", createdOn: day(2026, 12, 1), in: store)
        savedItem("Hosting", 240, rate: gst, in: store)
        savedItem("hosting", 240, rate: gst, in: store)
        savedItem("Hosting", description: "One year", 240, rate: gst, in: store)
        savedItem("Hosting", 250, rate: gst, in: store)
        savedItem("Hosting", 240, .inclusive, rate: gst, in: store)
        savedItem("Hosting", 240, in: store)

        #expect(try SyncDuplicates.remove(in: store.mainContext) == false)
        #expect(SavedItem.all(in: store.mainContext).count == 6)
    }
}
