import Foundation
@testable import Invoice_Bird
import SwiftData
import Testing

@MainActor
struct BusinessStepModelTests {
    private let australia = Locale(identifier: "en_AU")

    @Test func `it starts from the iPhone's region with INV-0001`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: australia)
        #expect(model.countryCode == "AU")
        #expect(model.countryName == "Australia")
        #expect(model.currencyLabel == "AUD $")
        #expect(model.prefix == "INV-")
        #expect(model.nextNumber == "0001")
        #expect(model.numberPreview == "Your first invoice will be INV-0001.")
    }

    @Test func `continuing stays off until the business has a name`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: australia)
        #expect(model.missing == "Enter your business name.")

        model.name = "   "
        #expect(model.missing == "Enter your business name.")

        model.name = "Feng Design"
        #expect(model.missing == nil)
    }

    @Test func `an email that doesn't look right shows its error after leaving the field`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: australia)
        model.name = "Feng Design"

        model.email = "spencer@"
        model.emailEdited()
        #expect(model.emailError == nil)
        #expect(model.missing == "Finish the email address to continue.")

        model.leftEmail()
        #expect(model.emailError == "This doesn't look like an email address.")
        #expect(model.missing == "Fix the email address to continue.")

        model.email = "spencer@fengdesign.com.au"
        model.emailEdited()
        #expect(model.emailError == nil)
        #expect(model.missing == nil)
    }

    @Test func `the email is optional`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: australia)
        model.name = "Feng Design"
        model.leftEmail()
        #expect(model.emailError == nil)
        #expect(model.missing == nil)
    }

    @Test func `the preview follows the prefix and number, so numbering can continue from another app`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: australia)
        model.prefix = "FD-"
        model.nextNumber = "1042"
        #expect(model.numberPreview == "Your first invoice will be FD-1042.")
        model.prefix = ""
        #expect(model.numberPreview == "Your first invoice will be 1042.")
    }

    @Test func `the next number must be digits`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: australia)
        model.name = "Feng Design"

        model.nextNumber = "10a"
        model.nextNumberEdited()
        #expect(model.missing == "Finish the next invoice number to continue.")
        model.leftNextNumber()
        #expect(model.nextNumberError == "Use digits only, like 0042.")
        #expect(model.missing == "Fix the next invoice number to continue.")

        model.nextNumber = ""
        model.nextNumberEdited()
        #expect(model.nextNumberError == nil)
        #expect(model.missing == "Enter the next invoice number.")
    }

    @Test func `picking a country brings its currency`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: australia)
        model.countryCode = "CA"
        #expect(model.countryName == "Canada")
        #expect(model.currencyLabel == "CAD $")
    }

    @Test func `an iPhone set to a region that isn't a country starts with no country`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: Locale(identifier: "en_001@currency=EUR"))
        #expect(model.countryCode == nil)
        #expect(model.countryName == nil)
        #expect(model.currencyCode == "EUR")
    }

    @Test func `continuing saves the business`() throws {
        let store = try emptyStore()
        let model = BusinessStepModel(context: store.mainContext, locale: australia)
        model.name = "  Feng Design "
        model.email = " spencer@fengdesign.com.au "
        model.countryCode = "CA"
        model.prefix = "FD-"
        model.nextNumber = "1042"

        try model.save()

        let profile = try #require(try ModelContext(store).fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(profile.name == "Feng Design")
        #expect(profile.email == "spencer@fengdesign.com.au")
        #expect(profile.countryCode == "CA")
        #expect(profile.currencyCode == "CAD")
        #expect(profile.paperSize == .letter)
        #expect(profile.numberPrefix == "FD-")
        #expect(profile.nextInvoiceNumber == "1042")
        #expect(profile.setupFinishedAt == nil)
    }

    @Test func `going back shows what was saved, and saving again updates it`() throws {
        let store = try emptyStore()
        let first = BusinessStepModel(context: store.mainContext, locale: australia)
        first.name = "Feng Design"
        try first.save()

        let back = BusinessStepModel(context: store.mainContext, locale: australia)
        #expect(back.name == "Feng Design")
        back.name = "Feng Design Studio"
        back.email = ""
        try back.save()

        let profiles = try store.mainContext.fetch(FetchDescriptor<BusinessProfile>())
        #expect(profiles.map(\.name) == ["Feng Design Studio"])
        #expect(profiles.first?.email == nil)
    }
}
