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

    /// ✓: saves what was changed on this screen, blanks as nothing; everything else stays as it is now, so a change
    /// made meanwhile elsewhere (Add address on an invoice, or the other iPhone through iCloud) isn't put back. A new
    /// country also brings its currency.
    func save() throws {
        guard canSave else { throw ProfileError.incomplete }
        let was = opened ?? fields
        if name != was.name {
            settings.name = name.trimmed
        }
        if email != was.email {
            settings.email = email.trimmed.nilIfBlank
        }
        if phone != was.phone {
            settings.phone = phone.trimmed.nilIfBlank
        }
        if website != was.website {
            settings.website = website.trimmed.nilIfBlank
        }
        if taxID != was.taxID {
            settings.taxID = taxID.trimmed.nilIfBlank
        }
        if paymentDetails != was.paymentDetails {
            settings.paymentDetails = paymentDetails.trimmed
        }
        if countryCode != was.countryCode, countryCode != settings.countryCode {
            settings.setCountry(countryCode)
        }
        saveAddress(changedFrom: was)
        try context.saveOrRollback()
        opened = fields
    }

    /// The address as one value: what's saved now, with the parts changed here put in.
    private func saveAddress(changedFrom was: Fields) {
        let now = settings.address
        func part(_ value: String, _ old: String, _ current: String?) -> String? {
            value == old ? current : value.trimmed.nilIfBlank
        }
        let address = PostalAddress(
            street: part(street, was.street, now?.street),
            street2: part(street2, was.street2, now?.street2),
            city: part(city, was.city, now?.city),
            state: part(state, was.state, now?.state),
            postcode: part(postcode, was.postcode, now?.postcode),
            countryCode: (countryCode == was.countryCode ? now?.countryCode : nil) ?? countryCode.nilIfBlank,
        )
        guard address != now else { return }
        // Nothing but a country is no address: the business's country is kept on its own.
        settings.address = address == PostalAddress(countryCode: address.countryCode) ? nil : address
    }
}
