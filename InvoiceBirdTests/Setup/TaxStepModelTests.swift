import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct TaxStepModelTests {
    private func model(country: String, in store: ModelContainer) throws -> TaxStepModel {
        let profile = BusinessProfile(name: "Feng Design")
        profile.setCountryInSetup(country)
        store.mainContext.insert(profile)
        try store.mainContext.save()
        return TaxStepModel(context: store.mainContext, profile: profile, locale: Locale(identifier: "en_\(country)"))
    }

    @Test func `it starts like the board: GST pre-filled, no rate, Finish waiting`() throws {
        let store = try emptyStore()
        let step = try model(country: "AU", in: store)

        #expect(step.tax.taxWord == "GST")
        #expect(step.rows.map(\.input.name) == ["GST"])
        #expect(step.rows.map(\.input.percent) == [""])
        #expect(step.ratesHeading == "Your rate")
        #expect(step.missing == "Enter a rate, or turn on “I'm not registered for GST”.")

        step.rows[0].input.percent = "10"
        #expect(step.missing == nil)
    }

    @Test func `rates can be added and removed, but not the first`() throws {
        let store = try emptyStore()
        let step = try model(country: "AU", in: store)
        step.rows[0].input.percent = "10"

        step.addRate()
        #expect(step.rows.count == 2)
        #expect(step.ratesHeading == "Your rates")
        #expect(step.rows[1].input.name.isEmpty)
        #expect(step.missing == "Fill in or remove the empty rate.")

        #expect(!step.canRemove(step.rows[0]))
        #expect(step.canRemove(step.rows[1]))
        step.remove(step.rows[1])
        #expect(step.rows.count == 1)
        #expect(step.missing == nil)
    }

    @Test func `a Canadian rate can add a second part, shown charged together`() throws {
        let store = try emptyStore()
        let step = try model(country: "CA", in: store)
        #expect(step.tax.offersSecondPart)

        step.addSecondPart(to: step.rows[0])
        #expect(step.rows[0].input.secondPart == TaxRateInput.Part(name: "PST", percent: ""))
        #expect(step.combined(for: step.rows[0]) == nil)

        step.rows[0].input.percent = "5"
        step.rows[0].input.secondPart?.percent = "7"
        #expect(step.combined(for: step.rows[0]) == TaxStepModel.Combined(
            label: "Charged together as GST + PST",
            percent: "12%",
        ))

        step.removeSecondPart(from: step.rows[0])
        #expect(step.rows[0].input.secondPart == nil)
    }

    @Test func `an Australian rate offers no second part`() throws {
        let store = try emptyStore()
        let step = try model(country: "AU", in: store)
        step.addSecondPart(to: step.rows[0])
        #expect(step.rows[0].input.secondPart == nil)
    }

    @Test func `a rate's errors show after leaving it and clear once it's fixed`() throws {
        let store = try emptyStore()
        let step = try model(country: "AU", in: store)
        step.rows[0].input.percent = "110"
        step.addRate()
        step.rows[1].input.percent = "0"
        let (gst, unnamed) = (step.rows[0], step.rows[1])

        step.edited(gst)
        #expect(step.errors(for: gst) == TaxStepModel.RowErrors())
        #expect(step.missing == "Finish the rate above to continue.")

        step.left(gst)
        #expect(step.missing == "Fix the rate above to continue.")
        step.left(unnamed)
        #expect(step.errors(for: gst).percent == "Enter a rate from 0 to 100%.")
        #expect(step.errors(for: unnamed).name == "Give this rate a name, like GST.")

        step.rows[0].input.percent = "10"
        step.edited(step.rows[0])
        #expect(step.errors(for: step.rows[0]) == TaxStepModel.RowErrors())
    }

    @Test func `finishing setup saves the rates and finishes setup`() throws {
        let store = try emptyStore()
        let step = try model(country: "AU", in: store)
        step.amountsAre = .inclusive
        step.rows[0].input.percent = "10"
        step.addRate()
        step.rows[1].input = TaxRateInput(name: "GST free", percent: "0")

        try step.finish(now: day(2026, 12, 13))

        let profile = try #require(try store.mainContext.fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(profile.defaultTaxRate?.parts == TaxRateParts(name: "GST", percent: 10))
        #expect(profile.defaultAmountsAre == .inclusive)
        #expect(profile.setupFinishedAt == day(2026, 12, 13))
        #expect(try store.mainContext.fetch(FetchDescriptor<TaxRate>()).count == 2)
        #expect(try SetupProgress.resumeStep(in: store.mainContext) == nil)
    }

    @Test func `not registered finishes setup with no rates`() throws {
        let store = try emptyStore()
        let step = try model(country: "AU", in: store)
        step.notRegistered = true
        #expect(step.missing == nil)

        try step.finish(now: day(2026, 12, 13))

        let profile = try #require(try store.mainContext.fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(profile.notRegistered)
        #expect(profile.setupFinishedAt != nil)
        #expect(try store.mainContext.fetch(FetchDescriptor<TaxRate>()).isEmpty)
    }

    @Test func `finishing does nothing while something is missing`() throws {
        let store = try emptyStore()
        let step = try model(country: "AU", in: store)
        try step.finish(now: day(2026, 12, 13))
        let profile = try #require(try store.mainContext.fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(profile.setupFinishedAt == nil)
    }
}
