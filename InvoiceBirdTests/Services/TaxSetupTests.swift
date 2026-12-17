import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct TaxSetupTests {
    @Test func `several rates are saved in order and the first becomes the default`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)
        let result = TaxSetupInput.Result.rates(
            [TaxRateParts(name: "VAT", percent: 20), TaxRateParts(name: "Zero-rated", percent: 0)],
            amountsAre: .inclusive,
        )

        try TaxSetup.apply(result, to: profile, in: store.mainContext)

        var byCreation = FetchDescriptor<TaxRate>(sortBy: [SortDescriptor(\.createdAt)])
        byCreation.includePendingChanges = true
        let rates = try store.mainContext.fetch(byCreation)
        #expect(rates.map(\.name) == ["VAT", "Zero-rated"])
        #expect(profile.defaultTaxRate?.name == "VAT")
        #expect(profile.defaultAmountsAre == .inclusive)
        #expect(profile.notRegistered == false)
    }

    @Test func `a two-part rate keeps both parts (Canada)`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Maple Design")
        store.mainContext.insert(profile)
        let gstPlusPST = TaxRateParts(components: [
            TaxComponent(name: "GST", percent: 5),
            TaxComponent(name: "PST", percent: 7),
        ])

        try TaxSetup.apply(.rates([gstPlusPST], amountsAre: .exclusive), to: profile, in: store.mainContext)

        #expect(profile.defaultTaxRate?.parts == gstPlusPST)
        #expect(profile.defaultTaxRate?.secondPart == TaxComponent(name: "PST", percent: 7))
    }

    @Test func `not registered saves no rates and starts invoices with no tax`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)

        try TaxSetup.apply(.notRegistered, to: profile, in: store.mainContext)

        #expect(try store.mainContext.fetch(FetchDescriptor<TaxRate>()).isEmpty)
        #expect(profile.notRegistered)
        #expect(profile.defaultTaxRate == nil)
        let invoice = try Invoice.makeNew(in: store.mainContext, settings: profile, today: day(2026, 12, 7))
        #expect(invoice.amountsAre == .noTax)
    }

    @Test func `finishing setup again replaces the rates instead of adding more`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)
        try TaxSetup.apply(
            .rates([TaxRateParts(name: "GST", percent: 10)], amountsAre: .exclusive),
            to: profile,
            in: store.mainContext,
        )

        try TaxSetup.apply(
            .rates(
                [TaxRateParts(name: "GST", percent: 10), TaxRateParts(name: "GST free", percent: 0)],
                amountsAre: .exclusive,
            ),
            to: profile,
            in: store.mainContext,
        )

        #expect(try store.mainContext.fetch(FetchDescriptor<TaxRate>()).map(\.name).sorted() == ["GST", "GST free"])
        #expect(profile.defaultTaxRate?.name == "GST")
    }

    @Test func `switching to not registered removes the rates setup made`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)
        try TaxSetup.apply(
            .rates([TaxRateParts(name: "GST", percent: 10)], amountsAre: .exclusive),
            to: profile,
            in: store.mainContext,
        )

        try TaxSetup.apply(.notRegistered, to: profile, in: store.mainContext)

        #expect(try store.mainContext.fetch(FetchDescriptor<TaxRate>()).isEmpty)
        #expect(profile.defaultTaxRate == nil)
        #expect(profile.notRegistered)
    }

    @Test func `rates already here from iCloud, older than this business, are left alone`() throws {
        let store = try emptyStore()
        let fromICloud = TaxRate(name: "GST", percent: 10)
        fromICloud.createdAt = day(2026, 12, 1)
        store.mainContext.insert(fromICloud)
        let profile = BusinessProfile(name: "Set up while waiting")
        profile.createdAt = day(2026, 12, 17)
        store.mainContext.insert(profile)

        try TaxSetup.apply(.notRegistered, to: profile, in: store.mainContext)

        #expect(try store.mainContext.fetch(FetchDescriptor<TaxRate>()).map(\.name) == ["GST"])
        #expect(fromICloud.isArchived == false, "the other iPhone's business still uses it")
    }
}
