import Foundation
import InvoiceKit
import SwiftData

/// The rows on "You're All Set" (board OnboardDone): Business, Currency, First invoice and Tax.
struct SetupSummary {
    let business: String
    /// "AUD $".
    let currency: String
    /// The number the first invoice will get, e.g. "FD-1042".
    let firstInvoice: String
    /// "GST 10%, GST free 0%", or "Not registered for GST" in the country's own words.
    let tax: String

    @MainActor
    init(profile: BusinessProfile, in context: ModelContext) throws {
        business = profile.name
        currency = CountryList(locale: Locale(identifier: "en"))
            .currencyLabel(country: profile.countryCode, currencyCode: profile.currencyCode)
        firstInvoice = profile.numberPrefix + profile.nextInvoiceNumber
        if profile.notRegistered {
            tax = CountryTax(countryCode: profile.countryCode).notRegisteredSummary
        } else {
            let rates = try context.fetch(FetchDescriptor<TaxRate>(sortBy: [SortDescriptor(\.createdAt)]))
            // Only setup's own: older rates came from iCloud with another iPhone's business.
            tax = rates.filter { $0.isFromSetup(of: profile) }.map(\.parts.summary).joined(separator: ", ")
        }
    }
}
