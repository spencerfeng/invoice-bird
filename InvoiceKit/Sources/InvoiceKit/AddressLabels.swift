/// Which words a billing address's fields use in a country (DESIGN.md, PostalAddress): Suburb and Postcode in
/// Australia, City and ZIP code in the US, Town and Postcode in the UK, City and Postcode elsewhere. The app
/// writes the words, so they can be translated.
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
