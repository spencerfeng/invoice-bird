import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct SetupSummaryTests {
    @Test func `the summary lists the business, currency, first invoice and rates`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        profile.setCountryInSetup("AU")
        profile.numberPrefix = "FD-"
        profile.nextInvoiceNumber = "1042"
        store.mainContext.insert(profile)
        try TaxSetup.apply(
            .rates(
                [TaxRateParts(name: "GST", percent: 10), TaxRateParts(name: "GST free", percent: 0)],
                amountsAre: .exclusive,
            ),
            to: profile,
            in: store.mainContext,
        )

        let summary = try SetupSummary(profile: profile, in: store.mainContext)
        #expect(summary.business == "Feng Design")
        #expect(summary.currency == "AUD $")
        #expect(summary.firstInvoice == "FD-1042")
        #expect(summary.tax == "GST 10%, GST free 0%")
    }

    @Test func `a business that isn't registered says so in its own words`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        profile.setCountryInSetup("AU")
        store.mainContext.insert(profile)
        try TaxSetup.apply(.notRegistered, to: profile, in: store.mainContext)

        #expect(try SetupSummary(profile: profile, in: store.mainContext).tax == "Not registered for GST")
    }

    @Test func `rates from iCloud for another iPhone's business aren't listed as this setup's`() throws {
        let store = try emptyStore()
        let fromICloud = TaxRate(name: "VAT", percent: 20)
        fromICloud.createdAt = day(2026, 12, 1)
        store.mainContext.insert(fromICloud)
        let profile = BusinessProfile(name: "Feng Design")
        profile.setCountryInSetup("AU")
        store.mainContext.insert(profile)
        try TaxSetup.apply(
            .rates([TaxRateParts(name: "GST", percent: 10)], amountsAre: .exclusive),
            to: profile,
            in: store.mainContext,
        )

        #expect(try SetupSummary(profile: profile, in: store.mainContext).tax == "GST 10%")
    }
}
