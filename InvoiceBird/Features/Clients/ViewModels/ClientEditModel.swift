import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The New client and Edit client sheet (board ClientEdit, ✕ / ✓): company, contact, email, phone, billing address
/// and more. Only Company is required.
@Observable
@MainActor
final class ClientEditModel {
    var company = ""
    var contact = ""
    var email = ""
    var phone = ""
    var street = ""
    var street2 = ""
    var city = ""
    var state = ""
    var postcode = ""
    /// ISO code; nil only if the business has no country and the client none either.
    var countryCode: String?
    var taxID = ""
    var notes = ""

    let isNew: Bool
    /// Every country, for the Country row's picker.
    let countries = CountryList(locale: Locale(identifier: "en"))
    private var emailFeedback = FieldFeedback<String>()
    private let context: ModelContext
    /// The client being edited; nil for a new one.
    let client: Client?

    /// A new client when `client` is nil. The country starts as the business's own unless the client has one.
    init(context: ModelContext, client: Client? = nil, businessCountry: String) {
        self.context = context
        self.client = client
        isNew = client == nil
        let address = client?.address
        countryCode = address?.countryCode?.nilIfBlank ?? businessCountry.nilIfBlank
        guard let client else { return }
        company = client.name
        contact = client.contactName ?? ""
        email = client.email ?? ""
        phone = client.phone ?? ""
        street = address?.street ?? ""
        street2 = address?.street2 ?? ""
        city = address?.city ?? ""
        state = address?.state ?? ""
        postcode = address?.postcode ?? ""
        taxID = client.taxID ?? ""
        notes = client.notes ?? ""
    }

    /// Suburb or City or Town, Postcode or ZIP code, by the chosen country.
    var addressLabels: AddressLabels {
        AddressLabels(countryCode: countryCode ?? "")
    }

    var countryName: String? {
        countries.country(code: countryCode)?.name
    }

    /// ✓ is on once there's a company name and the email, if any, looks like one.
    var canSave: Bool {
        !company.trimmed.isEmpty && emailProblem == nil
    }

    /// The error under Email, shown once the user leaves the field (DESIGN.md, Saving and validation).
    var emailError: String? {
        emailFeedback.shown
    }

    func emailEdited() {
        emailFeedback.edited(problem: emailProblem)
    }

    func leftEmail() {
        emailFeedback.left(problem: emailProblem)
    }

    /// Nil when the email is empty (it's only needed to send) or looks like an address.
    private var emailProblem: String? {
        email.trimmed.isEmpty || EmailAddress.looksValid(email.trimmed) ?
            nil : String(localized: "This doesn't look like an email address.")
    }

    /// ✓: creates the client, or updates the one being edited. Text is trimmed; blank fields are stored as empty.
    @discardableResult
    func save() throws -> Client {
        let target = client ?? {
            let new = Client(name: "")
            context.insert(new)
            return new
        }()
        target.name = company.trimmed
        target.contactName = contact.trimmed.nilIfBlank
        target.email = email.trimmed.nilIfBlank
        target.phone = phone.trimmed.nilIfBlank
        target.address = PostalAddress(
            street: street.trimmed.nilIfBlank,
            street2: street2.trimmed.nilIfBlank,
            city: city.trimmed.nilIfBlank,
            state: state.trimmed.nilIfBlank,
            postcode: postcode.trimmed.nilIfBlank,
            countryCode: countryCode,
        )
        target.taxID = taxID.trimmed.nilIfBlank
        target.notes = notes.trimmed.nilIfBlank
        try context.save()
        return target
    }

    /// The red button at the bottom of Edit client: Delete, Archive or Unarchive. Nil for a new client.
    var removal: Client.ListAction? {
        client?.listAction
    }

    /// Does what ``removal`` says, after the user confirmed it.
    func remove() throws {
        guard let client else { return }
        try client.perform(client.listAction, in: context)
    }
}

private extension String {
    var trimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
