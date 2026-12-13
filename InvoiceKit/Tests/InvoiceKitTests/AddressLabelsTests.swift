@testable import InvoiceKit
import Testing

struct AddressLabelsTests {
    @Test(arguments: [
        ("AU", AddressLabels.City.suburb, AddressLabels.Postcode.postcode),
        ("US", .city, .zipCode),
        ("GB", .town, .postcode),
        ("NZ", .city, .postcode),
        ("", .city, .postcode),
    ])
    func `address labels follow the country`(
        country: String,
        city: AddressLabels.City,
        postcode: AddressLabels.Postcode,
    ) {
        let labels = AddressLabels(countryCode: country)
        #expect(labels.city == city)
        #expect(labels.postcode == postcode)
    }
}
