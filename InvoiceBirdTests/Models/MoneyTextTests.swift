import Foundation
@testable import Invoice_Bird
import InvoiceKit
import Testing

/// Amounts written beside their currency's code, on the PDF ("Total AUD $2,580.00") and in the email
/// ("$2,580.00 AUD"): the short symbol, or just the number where the currency has none.
struct MoneyTextTests {
    private let australia = Locale(identifier: "en_AU")

    private func money(_ code: String) throws -> Money {
        try Money(Decimal(2580), currency: #require(Currency(code: code)))
    }

    @Test func `beside its code an amount takes the currency's short symbol, whatever the iPhone's region`() throws {
        #expect(try money("AUD").textBesideCode(locale: australia) == "$2,580.00")
        #expect(try money("USD").textBesideCode(locale: australia) == "$2,580.00", "not USD 2,580.00")
        #expect(try money("GBP").textBesideCode(locale: australia) == "£2,580.00")
    }

    @Test func `a currency with no short symbol is just the number, never its code twice`() throws {
        let text = try money("CHF").textBesideCode(locale: australia)
        #expect(text.contains("CHF") == false)
        #expect(text.contains("2,580.00"))
    }
}
