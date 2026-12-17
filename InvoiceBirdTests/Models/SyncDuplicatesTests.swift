import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Two iPhones used on the free plan, then Premium turned on: their data merges through iCloud, and what both set
/// up is de-duplicated (DESIGN.md, iCloud sync). Both iPhones pick the same one to keep.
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
}
