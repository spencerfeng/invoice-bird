import Contacts
import Foundation

/// A postal address as the user typed it. Every field is optional; labels and print order follow the country.
struct PostalAddress: Codable, Hashable {
    var street: String?
    var street2: String?
    var city: String?
    var state: String?
    var postcode: String?
    /// ISO 3166 code, e.g. "AU".
    var countryCode: String?
}

extension PostalAddress {
    /// The address in its country's own order (via `CNPostalAddressFormatter`), one line per row, for the PDF.
    /// The country line is left out when it matches the business's own country.
    func formatted(businessCountryCode: String?) -> String {
        let address = CNMutablePostalAddress()
        address.street = [street, street2].compactMap { $0?.nilIfBlank }.joined(separator: "\n")
        address.city = city ?? ""
        address.state = state ?? ""
        address.postalCode = postcode ?? ""
        if let countryCode = countryCode?.nilIfBlank {
            address.isoCountryCode = countryCode.lowercased()
            if countryCode.uppercased() != businessCountryCode?.uppercased() {
                address.country = Locale(identifier: "en").localizedString(forRegionCode: countryCode) ?? countryCode
            }
        }
        return CNPostalAddressFormatter.string(from: address, style: .mailingAddress)
    }
}
