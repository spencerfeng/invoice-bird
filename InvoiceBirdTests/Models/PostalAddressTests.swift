@testable import Invoice_Bird
import Testing

struct PostalAddressTests {
    private let surryHills = PostalAddress(
        street: "12 Harbour Street", city: "Surry Hills", state: "NSW", postcode: "2010", countryCode: "AU",
    )

    @Test func `a client in the business's country prints without the country`() {
        #expect(surryHills.formatted(businessCountryCode: "AU") == "12 Harbour Street\nSurry Hills NSW 2010")
    }

    @Test func `a client abroad prints with the country`() {
        #expect(surryHills.formatted(businessCountryCode: "GB") == "12 Harbour Street\nSurry Hills NSW 2010\nAustralia")
    }

    @Test func `each country prints in its own order`() {
        let london = PostalAddress(street: "10 Downing Street", city: "London", postcode: "SW1A 2AA", countryCode: "GB")
        #expect(london.formatted(businessCountryCode: "GB") == "10 Downing Street\nLondon\nSW1A 2AA")
    }

    @Test func `blank fields leave no blank lines`() {
        let partial = PostalAddress(street: "  ", street2: nil, city: "Surry Hills", state: "NSW", countryCode: "AU")
        #expect(partial.formatted(businessCountryCode: "AU") == "Surry Hills NSW")
    }
}
