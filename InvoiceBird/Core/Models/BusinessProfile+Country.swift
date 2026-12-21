import Foundation
import InvoiceKit

extension BusinessProfile {
    /// Sets the country in setup: the currency follows (when there is one) and the paper size starts as the country's
    /// usual one.
    func setCountryInSetup(_ code: String) {
        setCountry(code)
        paperSize = PaperSize.default(forCountry: countryCode)
    }

    /// Changes the country later: the currency follows; the paper size and tax rates stay.
    func setCountry(_ code: String) {
        countryCode = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if let currency = RegionDefaults.currencyCode(forCountry: countryCode) {
            currencyCode = currency
        }
    }
}
