import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Setup's business step (boards OnboardBusiness, OnboardBusinessNumbers, OnboardBusinessError): name, optional email,
/// country (from the region, changeable) with currency, and numbering. No address or logo in setup.
@Observable
@MainActor
final class BusinessStepModel {
    var name = ""
    var email = ""
    /// ISO code, or nil when the region isn't a country.
    var countryCode: String?
    var prefix = "INV-"
    var nextNumber = "0001"

    private var emailFeedback = FieldFeedback<String>()
    private var nextNumberFeedback = FieldFeedback<String>()

    let countries: CountryList
    private let iPhoneCurrency: String
    private let context: ModelContext

    init(context: ModelContext, locale: Locale) {
        self.context = context
        countries = CountryList(locale: locale)
        let region = RegionDefaults(locale: locale)
        countryCode = region.countryCode
        iPhoneCurrency = region.currencyCode
        if let saved = existingProfile {
            name = saved.name
            email = saved.email ?? ""
            countryCode = saved.countryCode.isEmpty ? nil : saved.countryCode
            prefix = saved.numberPrefix
            nextNumber = saved.nextInvoiceNumber
        }
    }

    /// Creates the business, or updates it on returning to this step. Saved at once, so setup reopens at Tax.
    func save() throws {
        let profile = existingProfile ?? {
            let new = BusinessProfile(name: "")
            context.insert(new)
            return new
        }()
        profile.name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.email = trimmedEmail.isEmpty ? nil : trimmedEmail
        if let countryCode {
            profile.setCountryInSetup(countryCode)
        } else {
            profile.countryCode = ""
        }
        profile.currencyCode = currencyCode
        profile.numberPrefix = prefix
        profile.nextInvoiceNumber = nextNumber.trimmingCharacters(in: .whitespaces)
        try context.save()
    }

    private var existingProfile: BusinessProfile? {
        try? BusinessProfile.current(in: context)
    }

    var countryName: String? {
        countries.country(code: countryCode)?.name
    }

    /// Follows the country; the iPhone's own currency when no country is chosen.
    var currencyCode: String {
        countryCode.flatMap(RegionDefaults.currencyCode(forCountry:)) ?? iPhoneCurrency
    }

    /// The currency label, as in the country picker.
    var currencyLabel: String {
        countries.currencyLabel(country: countryCode, currencyCode: currencyCode)
    }

    /// The grey line above Continue saying what's still needed, or nil when Continue can be pressed.
    var missing: String? {
        if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return String(localized: "Enter your business name.")
        }
        if emailProblem != nil {
            // Point at the field only once its error shows (after leaving it).
            return emailError == nil ?
                String(localized: "Finish the email address to continue.") :
                String(localized: "Fix the email address to continue.")
        }
        if nextNumber.trimmingCharacters(in: .whitespaces).isEmpty {
            return String(localized: "Enter the next invoice number.")
        }
        if nextNumberProblem != nil {
            return nextNumberError == nil ?
                String(localized: "Finish the next invoice number to continue.") :
                String(localized: "Fix the next invoice number to continue.")
        }
        return nil
    }

    /// The error under Next number, shown once the user leaves the field.
    var nextNumberError: String? {
        nextNumberFeedback.shown
    }

    func nextNumberEdited() {
        nextNumberFeedback.edited(problem: nextNumberProblem)
    }

    func leftNextNumber() {
        nextNumberFeedback.left(problem: nextNumberProblem)
    }

    /// Digits only, leading zeros kept (InvoiceKit's numbering rule). Empty is incomplete, not an error.
    private var nextNumberProblem: String? {
        let typed = nextNumber.trimmingCharacters(in: .whitespaces)
        guard !typed.isEmpty else { return nil }
        return InvoiceNumbering(prefix: prefix, nextNumber: typed) == nil ?
            String(localized: "Use digits only, like 0042.") : nil
    }

    /// The error under Email, shown once the user leaves the field.
    var emailError: String? {
        emailFeedback.shown
    }

    func emailEdited() {
        emailFeedback.edited(problem: emailProblem)
    }

    func leftEmail() {
        emailFeedback.left(problem: emailProblem)
    }

    /// Nil when the email is empty (it's optional) or looks like an address.
    private var emailProblem: String? {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty || EmailAddress
            .looksValid(trimmed) ? nil : String(localized: "This doesn't look like an email address.")
    }

    /// The first invoice's number, as a sentence.
    var numberPreview: String {
        String(localized: "Your first invoice will be \(prefix)\(nextNumber).")
    }
}
