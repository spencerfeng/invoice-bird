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
    /// The address in its country's order (`CNPostalAddressFormatter`), one line per row, without the country when it's
    /// the business's own.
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
