import Foundation
@testable import InvoiceKit
import Testing

struct DecimalTextTests {
    private let australia = Locale(identifier: "en_AU")
    private let germany = Locale(identifier: "de_DE")

    @Test func `reads plain numbers with the iPhone's decimal separator`() {
        #expect(DecimalText.parse("95.50", locale: australia)?.value == Decimal(string: "95.5"))
        #expect(DecimalText.parse("95,5", locale: germany)?.value == Decimal(string: "95.5"))
        #expect(DecimalText.parse("95.50", locale: australia)?.decimals == 2)
        #expect(DecimalText.parse(".5", locale: australia)?.value == Decimal(string: "0.5"))
    }

    @Test func `thousands separators are allowed where they can't be mistaken for decimals`() {
        #expect(DecimalText.parse("1,800.00", locale: australia)?.value == 1800)
        #expect(DecimalText.parse("1.800,00", locale: germany)?.value == 1800)
    }

    @Test func `junk is refused`() {
        #expect(DecimalText.parse("10abc", locale: australia) == nil)
        #expect(DecimalText.parse("1e2", locale: australia) == nil)
        #expect(DecimalText.parse("", locale: australia) == nil)
        #expect(DecimalText.parse("1.2.3", locale: australia) == nil)
    }

    @Test func `a leading minus is read, so callers can refuse it with their own message`() {
        #expect(DecimalText.parse("-5", locale: australia)?.value == -5)
    }

    @Test func `numbers in Indian grouping are read too, as an Indian-English iPhone writes them`() {
        let india = Locale(identifier: "en_IN")
        #expect(DecimalText.parse("1,50,000", locale: india)?.value == 150_000)
        #expect(DecimalText.parse("12,34,567.50", locale: india)?.value == Decimal(string: "1234567.5"))
        #expect(DecimalText.parse("1,50,00", locale: india) == nil)
        #expect(DecimalText.parse("1,8", locale: australia) == nil)
    }
}
