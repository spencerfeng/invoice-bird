import Foundation
@testable import InvoiceKit
import Testing

struct CurrencyTests {
    @Test(arguments: [
        ("AUD", 2), ("GBP", 2), ("CAD", 2), ("USD", 2), ("EUR", 2),
        ("JPY", 0), ("KRW", 0), ("ISK", 0), ("CLP", 0),
        ("BHD", 3), ("KWD", 3), ("JOD", 3),
    ])
    func `minor units follow the currency`(code: String, digits: Int) throws {
        let currency = try #require(Currency(code: code))
        #expect(currency.minorUnits == digits)
    }

    @Test func `codes are trimmed and uppercased`() {
        #expect(Currency(code: " aud ") == .aud)
        #expect(Currency(code: "aud")?.code == "AUD")
    }

    @Test(arguments: ["", "XYZ", "AU", "AUDD", "XAU", "XXX", "XTS"])
    func `unknown and non-money codes are rejected`(code: String) {
        #expect(Currency(code: code) == nil)
    }

    @Test func `encodes as its code`() throws {
        let data = try JSONEncoder().encode(Currency.aud)
        #expect(String(bytes: data, encoding: .utf8) == #""AUD""#)
    }

    @Test func `decoding normalizes the code`() throws {
        let decoded = try JSONDecoder().decode(Currency.self, from: Data(#""aud""#.utf8))
        #expect(decoded == .aud)
    }

    @Test func `decoding an unknown code fails`() {
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Currency.self, from: Data(#""XYZ""#.utf8))
        }
    }
}
