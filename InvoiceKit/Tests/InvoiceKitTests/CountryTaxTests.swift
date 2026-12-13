@testable import InvoiceKit
import Testing

struct CountryTaxTests {
    @Test func `the tax word in Australia is GST`() {
        #expect(CountryTax(countryCode: "AU").taxWord == "GST")
    }

    static let euCountries = [
        "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU", "IE",
        "IT", "LV", "LT", "LU", "MT", "NL", "PL", "PT", "RO", "SK", "SI", "ES", "SE",
    ]

    @Test(arguments: ["AU", "NZ", "SG", "IN"])
    func `GST countries say GST`(country: String) {
        #expect(CountryTax(countryCode: country).taxWord == "GST")
    }

    @Test(arguments: ["GB", "IE", "ZA", "AE"] + euCountries)
    func `VAT countries say VAT`(country: String) {
        #expect(CountryTax(countryCode: country).taxWord == "VAT")
    }

    @Test func `the US says sales tax`() {
        #expect(CountryTax(countryCode: "US").taxWord == "Sales tax")
    }

    @Test(arguments: ["CA", "JP", "BR", "XX", "", nil] as [String?])
    func `every other country, Canada included, says Tax`(country: String?) {
        #expect(CountryTax(countryCode: country).taxWord == "Tax")
    }

    @Test func `country codes are read in any case, ignoring spaces`() {
        #expect(CountryTax(countryCode: " au ") == CountryTax(countryCode: "AU"))
        #expect(CountryTax(countryCode: "au\n") == CountryTax(countryCode: "AU"))
    }

    @Test(arguments: [
        ("AU", "I'm not registered for GST"),
        ("GB", "I'm not VAT registered"),
        ("US", "I don't charge sales tax"),
        ("CA", "I don't charge tax"),
        ("JP", "I don't charge tax"),
    ])
    func `the not-registered checkbox is worded for the country`(country: String, label: String) {
        #expect(CountryTax(countryCode: country).notRegisteredLabel == label)
    }

    @Test(arguments: [
        ("AU", "Plus GST", "Including GST"),
        ("GB", "Plus VAT", "Including VAT"),
        ("US", "Plus sales tax", "Including sales tax"),
        ("CA", "Plus tax", "Including tax"),
    ])
    func `prices are plus or including the tax word`(country: String, plus: String, including: String) {
        let tax = CountryTax(countryCode: country)
        #expect(tax.pricesPlusLabel == plus)
        #expect(tax.pricesIncludingLabel == including)
    }

    @Test(arguments: [("AU", "GST"), ("GB", "VAT"), ("US", "Sales tax"), ("CA", "GST"), ("IN", "CGST"), ("JP", "Tax")])
    func `the first rate's name starts as the country's tax`(country: String, name: String) {
        #expect(CountryTax(countryCode: country).suggestedRateName == name)
    }

    @Test(arguments: [("CA", true), ("IN", true), ("AU", false), ("GB", false), ("US", false), ("JP", false)])
    func `only Canada and India offer a second part in setup`(country: String, offered: Bool) {
        #expect(CountryTax(countryCode: country).offersSecondPart == offered)
    }

    @Test(arguments: [
        ("AU", true, "Tax Invoice"),
        ("SG", true, "Tax Invoice"),
        ("AE", true, "Tax Invoice"),
        ("IN", true, "Tax Invoice"),
        ("AU", false, "Invoice"),
        ("SG", false, "Invoice"),
        ("NZ", true, "Invoice"),
        ("GB", true, "Invoice"),
        ("US", true, "Invoice"),
        ("JP", true, "Invoice"),
    ])
    func `registered businesses in AU, SG, AE and IN title the PDF Tax Invoice`(
        country: String, registered: Bool, title: String,
    ) {
        #expect(CountryTax(countryCode: country).documentTitle(registered: registered) == title)
    }

    @Test(arguments: [
        ("AU", "ABN"), ("NZ", "GST number"), ("SG", "GST number"), ("IN", "GSTIN"),
        ("GB", "VAT number"), ("IE", "VAT number"), ("DE", "VAT number"), ("ZA", "VAT number"), ("AE", "TRN"),
        ("CA", "GST/HST number"), ("US", "EIN"), ("JP", "Tax ID"),
    ])
    func `the tax ID is labelled the way the country names it`(country: String, label: String) {
        #expect(CountryTax(countryCode: country).taxIDLabel == label)
    }

    @Test(arguments: [("CA", "PST"), ("IN", "SGST")] as [(String, String?)])
    func `a second part starts named for the country`(country: String, name: String?) {
        #expect(CountryTax(countryCode: country).suggestedSecondPartName == name)
    }

    @Test(arguments: ["AU", "GB", "US", "JP"])
    func `countries without a second part suggest no name for one`(country: String) {
        #expect(CountryTax(countryCode: country).suggestedSecondPartName == nil)
    }
}
