import Foundation
import InvoiceKit

extension BusinessProfile {
    /// Sets the country in setup: the currency follows it (when the country has one) and the paper size starts
    /// as the country's usual size, Letter in the US and Canada, A4 elsewhere.
    func setCountryInSetup(_ code: String) {
        setCountry(code)
        paperSize = PaperSize.default(forCountry: countryCode)
    }

    /// Changes the country later, from Your business. The currency follows it (when the country has one).
    /// The paper size stays as it is (change it in Settings), and so do the tax rates.
    func setCountry(_ code: String) {
        countryCode = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if let currency = RegionDefaults.currencyCode(forCountry: countryCode) {
            currencyCode = currency
        }
    }
}
