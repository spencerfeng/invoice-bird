import Foundation
@testable import InvoiceKit
import Testing

struct MoneyTests {
    @Test(arguments: [
        ("1.005", "1.01"),
        ("0.125", "0.13"),
        ("2.345", "2.35"),
        ("0.005", "0.01"),
        ("2.344999", "2.34"),
        ("-0.005", "-0.01"),
        ("-1.235", "-1.24"),
    ])
    func `halves round away from zero, never to even`(value: String, expected: String) {
        #expect(aud(value).rounded() == aud(expected))
    }

    @Test func `yen rounds to whole units`() {
        #expect(jpy("100.5").rounded() == jpy("101"))
        #expect(jpy("123.4").rounded() == jpy("123"))
    }

    @Test func `three-digit currencies round to a thousandth`() throws {
        let bhd = try #require(Currency(code: "BHD"))
        #expect(money("1.0005", bhd).rounded() == money("1.001", bhd))
    }

    @Test func `adds and scales in the same currency`() {
        #expect(aud("1.50") + aud("2.25") == aud("3.75"))
        #expect(aud("5") - aud("1.25") == aud("3.75"))
        #expect(aud("0.335") * dec("3") == aud("1.005"))
    }

    @Test func `zero carries its currency`() {
        #expect(Money.zero(.jpy) == jpy("0"))
        #expect(Money.zero(.jpy).currency == .jpy)
    }

    @Test func `equal amounts are equal however they are written`() {
        #expect(aud("100") == aud("100.00"))
        #expect(Set([aud("100"), aud("100.00")]).count == 1)
    }

    @Test func `same amount in another currency is not equal`() {
        #expect(aud("1") != gbp("1"))
    }

    @Test func `round-trips through JSON`() throws {
        let original = aud("12.34")
        let decoded = try JSONDecoder().decode(Money.self, from: JSONEncoder().encode(original))
        #expect(decoded == original)
    }

    @Test func `decoding normalizes the currency code`() throws {
        let json = Data(#"{"amount":1.5,"currency":"aud"}"#.utf8)
        let decoded = try JSONDecoder().decode(Money.self, from: json)
        #expect(decoded == aud("1.5"))
    }
}
