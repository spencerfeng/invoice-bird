import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Your business (board BusinessProfile): the business's details, its address and tax ID, saved on ✓.
@MainActor
struct BusinessProfileModelTests {
    private func profile(in store: ModelContainer) -> BusinessProfile {
        let profile = BusinessProfile(name: "Feng Design Studio")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        profile.email = "hello@fengdesign.com.au"
        profile.address = PostalAddress(
            street: "12 King St",
            city: "Sydney",
            state: "NSW",
            postcode: "2000",
            countryCode: "AU",
        )
        profile.taxID = "12 345 678 901"
        profile.paymentDetails = "BSB 062-000, Acc 1234 5678"
        store.mainContext.insert(profile)
        return profile
    }

    @Test func `it opens with the business as saved, and saves on ✓ with blanks left out`() throws {
        let store = try emptyStore()
        let saved = profile(in: store)
        let model = BusinessProfileModel(settings: saved, context: store.mainContext)

        #expect(model.name == "Feng Design Studio")
        #expect(model.city == "Sydney")
        #expect(model.taxID == "12 345 678 901")
        #expect(model.taxIDLabel == "ABN")
        #expect(model.hasChanges == false)

        model.name = "  Feng Design  "
        model.phone = "0400 000 000"
        model.website = " "
        model.street2 = "Level 3"
        model.taxID = ""
        #expect(model.hasChanges)
        try model.save()

        #expect(saved.name == "Feng Design")
        #expect(saved.phone == "0400 000 000")
        #expect(saved.website == nil)
        #expect(saved.address?.street2 == "Level 3")
        #expect(saved.address?.countryCode == "AU")
        #expect(saved.taxID == nil)
        #expect(store.mainContext.hasChanges == false)
    }

    @Test func `a name is required, and an email, if any, must look like one`() throws {
        let store = try emptyStore()
        let model = BusinessProfileModel(settings: profile(in: store), context: store.mainContext)

        model.name = " "
        #expect(model.canSave == false)
        #expect(throws: BusinessProfileModel.ProfileError.incomplete) { try model.save() }

        model.name = "Feng Design"
        model.email = "hello@"
        model.leftEmail()
        #expect(model.emailError == "This doesn't look like an email address.")
        #expect(model.canSave == false)
        model.email = ""
        #expect(model.canSave)
    }

    @Test func `changing the country relabels the address and tax ID, and saving switches the currency`() throws {
        let store = try emptyStore()
        let saved = profile(in: store)
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        saved.defaultTaxRate = gst
        let model = BusinessProfileModel(settings: saved, context: store.mainContext)
        #expect(model.addressLabels.city == .suburb)

        model.countryCode = "US"
        #expect(model.taxIDLabel == "EIN")
        #expect(model.addressLabels.postcode == .zipCode)
        #expect(model.countryName == "United States")
        #expect(saved.currencyCode == "AUD", "nothing changes until ✓")

        try model.save()
        #expect(saved.countryCode == "US")
        #expect(saved.currencyCode == "USD")
        #expect(saved.address?.countryCode == "US")
        #expect(saved.paperSize == .a4, "the paper size only changes in Settings")
        #expect(saved.defaultTaxRate == gst, "rates stay as they are")
    }

    @Test func `undoing an edit leaves nothing to discard, and a blank address saves as none`() throws {
        let store = try emptyStore()
        let saved = profile(in: store)
        let model = BusinessProfileModel(settings: saved, context: store.mainContext)

        model.phone = "0400 000 000"
        #expect(model.hasChanges)
        model.phone = ""
        #expect(model.hasChanges == false)

        model.street = ""
        model.city = " "
        model.state = ""
        model.postcode = ""
        try model.save()
        #expect(saved.address == nil, "a country alone is no address; the business's country is kept on its own")
        #expect(saved.countryCode == "AU")

        let noCountry = BusinessProfile(name: "No country")
        store.mainContext.insert(noCountry)
        let blank = BusinessProfileModel(settings: noCountry, context: store.mainContext)
        #expect(blank.countryName == nil)
        #expect(blank.taxIDLabel == "Tax ID")
        try blank.save()
        #expect(noCountry.address == nil)
    }

    @Test func `saving writes only what was changed here, so a change made elsewhere meanwhile is kept`() throws {
        let store = try emptyStore()
        let saved = profile(in: store)
        saved.address = nil
        let settingsScreen = BusinessProfileModel(settings: saved, context: store.mainContext)

        // Meanwhile, Add address on an invoice opened Your business too, or the other iPhone synced a change.
        let fromAnInvoice = BusinessProfileModel(settings: saved, context: store.mainContext)
        fromAnInvoice.street = "12 King St"
        fromAnInvoice.city = "Sydney"
        try fromAnInvoice.save()
        saved.paymentDetails = "PayID hello@fengdesign.com.au"

        settingsScreen.phone = "0400 000 000"
        try settingsScreen.save()

        #expect(saved.phone == "0400 000 000")
        #expect(saved.address?.city == "Sydney", "not put back to the empty address it opened with")
        #expect(saved.paymentDetails == "PayID hello@fengdesign.com.au")
    }

    @Test func `the address is saved as one, from what's there now and what was changed here`() throws {
        let store = try emptyStore()
        let saved = profile(in: store)
        let model = BusinessProfileModel(settings: saved, context: store.mainContext)

        saved.address?.postcode = "2010"
        model.street = "1 Crown St"
        try model.save()

        #expect(saved.address?.street == "1 Crown St")
        #expect(saved.address?.postcode == "2010")
        #expect(saved.address?.city == "Sydney")
    }
}
