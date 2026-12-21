/// A billing address's field names in a country (DESIGN.md, PostalAddress), such as Suburb and Postcode in Australia.
/// The app supplies the words, so they translate.
public struct AddressLabels: Hashable, Sendable {
    public enum City: Hashable, Sendable {
        case suburb, city, town
    }

    public enum Postcode: Hashable, Sendable {
        case postcode, zipCode
    }

    public let city: City
    public let postcode: Postcode

    public init(countryCode: String) {
        switch countryCode.uppercased() {
        case "AU":
            city = .suburb
            postcode = .postcode
        case "US":
            city = .city
            postcode = .zipCode
        case "GB":
            city = .town
            postcode = .postcode
        default:
            city = .city
            postcode = .postcode
        }
    }
}
