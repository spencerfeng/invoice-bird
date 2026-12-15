import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Your business (board BusinessProfile): name, email, phone, website, the address (labelled for its country),
/// the tax ID (labelled ABN, VAT number, EIN…) and payment details. Edits are kept here until ✓ saves them;
/// only Name is required. Changing the country also changes the currency, but not the rates or paper size.
@Observable
@MainActor
final class BusinessProfileModel {
    enum ProfileError: Error, Equatable {
        case incomplete
    }

    var name: String
    var email: String
    var phone: String
    var website: String
    var street: String
    var street2: String
    var city: String
    var state: String
    var postcode: String
    var countryCode: String
    var taxID: String
    var paymentDetails: String

    /// Every country, for the Country row's picker: built once and shared, since it lists every region.
    static let allCountries = CountryList(locale: Locale(identifier: "en"))
    var countries: CountryList {
        Self.allCountries
    }

    let settings: BusinessProfile
    private let context: ModelContext
    private var emailFeedback = FieldFeedback<String>()
    /// The fields as opened (or last saved), so Back knows whether there's anything to discard.
    private var opened: Fields?

    /// Every field, compared as a whole.
    private struct Fields: Equatable {
        let name, email, phone, website: String
        let street, street2, city, state, postcode, countryCode: String
        let taxID, paymentDetails: String
    }

    init(settings: BusinessProfile, context: ModelContext) {
        self.settings = settings
        self.context = context
        let address = settings.address
        name = settings.name
        email = settings.email ?? ""
        phone = settings.phone ?? ""
        website = settings.website ?? ""
        street = address?.street ?? ""
        street2 = address?.street2 ?? ""
        city = address?.city ?? ""
        state = address?.state ?? ""
        postcode = address?.postcode ?? ""
        countryCode = settings.countryCode
        taxID = settings.taxID ?? ""
        paymentDetails = settings.paymentDetails
        opened = fields
    }

    private var fields: Fields {
        Fields(
            name: name,
            email: email,
            phone: phone,
            website: website,
            street: street,
            street2: street2,
            city: city,
            state: state,
            postcode: postcode,
            countryCode: countryCode,
            taxID: taxID,
            paymentDetails: paymentDetails,
        )
    }

    var hasChanges: Bool {
        fields != opened
    }

    // MARK: Labels that follow the country

    var addressLabels: AddressLabels {
        AddressLabels(countryCode: countryCode)
    }

    /// "ABN", "VAT number", "EIN", or "Tax ID".
    var taxIDLabel: String {
        CountryTax(countryCode: countryCode).taxIDLabel
    }

    var countryName: String? {
        countries.country(code: countryCode)?.name
    }

    // MARK: Checks

    var canSave: Bool {
        !name.trimmed.isEmpty && emailProblem == nil
    }

    var emailError: String? {
        emailFeedback.shown
    }

    func emailEdited() {
        emailFeedback.edited(problem: emailProblem)
    }

    func leftEmail() {
        emailFeedback.left(problem: emailProblem)
    }

    private var emailProblem: String? {
        let trimmed = email.trimmed
        return trimmed.isEmpty || EmailAddress.looksValid(trimmed)
            ? nil : String(localized: "This doesn't look like an email address.")
    }

    // MARK: Saving

    /// ✓: saves every field, blanks as nothing. A new country also brings its currency.
    func save() throws {
        guard canSave else { throw ProfileError.incomplete }
        settings.name = name.trimmed
        settings.email = email.trimmed.nilIfBlank
        settings.phone = phone.trimmed.nilIfBlank
        settings.website = website.trimmed.nilIfBlank
        settings.taxID = taxID.trimmed.nilIfBlank
        settings.paymentDetails = paymentDetails.trimmed
        if countryCode != settings.countryCode {
            settings.setCountry(countryCode)
        }
        let address = PostalAddress(
            street: street.trimmed.nilIfBlank,
            street2: street2.trimmed.nilIfBlank,
            city: city.trimmed.nilIfBlank,
            state: state.trimmed.nilIfBlank,
            postcode: postcode.trimmed.nilIfBlank,
            countryCode: countryCode.nilIfBlank,
        )
        // Nothing but a country is no address: the business's country is kept on its own.
        settings.address = address == PostalAddress(countryCode: address.countryCode) ? nil : address
        try context.saveOrRollback()
        opened = fields
    }
}
