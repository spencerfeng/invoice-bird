import Foundation
@testable import InvoiceKit
import Testing

struct InvoiceTotalsTests {
    @Test func `empty invoice totals zero in its currency`() throws {
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: [])
        #expect(totals.subtotal == aud("0"))
        #expect(totals.taxLines.isEmpty)
        #expect(totals.tax == aud("0"))
        #expect(totals.total == aud("0"))
    }

    @Test func `mixed rates group tax by name and percent`() throws {
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: [
            LineInput(quantity: dec("1"), unitPrice: aud("100.00"), taxRate: gst10),
            LineInput(quantity: dec("1"), unitPrice: aud("50.00"), taxRate: gstFree),
            LineInput(quantity: dec("2"), unitPrice: aud("10.00"), taxRate: gst10),
        ])
        #expect(totals.subtotal == aud("170.00"))
        #expect(totals.taxLines == [
            TaxLine(name: "GST", percent: dec("10"), amount: aud("12.00")),
            TaxLine(name: "GST free", percent: dec("0"), amount: aud("0.00")),
        ])
        #expect(totals.total == aud("182.00"))
    }

    @Test func `same name with a different percent is a separate line`() throws {
        let reduced = TaxRateParts(name: "VAT", percent: dec("5"))
        let totals = try InvoiceTotals(currency: .gbp, amountsAre: .exclusive, lines: [
            LineInput(quantity: dec("1"), unitPrice: gbp("100.00"), taxRate: vat20),
            LineInput(quantity: dec("1"), unitPrice: gbp("100.00"), taxRate: reduced),
        ])
        #expect(totals.taxLines.map(\.percent) == [dec("20"), dec("5")])
        #expect(totals.total == gbp("225.00"))
    }

    @Test func `group tax is the sum of rounded line taxes`() throws {
        // Each line's 0.005 rounds to 0.01, so three lines give 0.03, not 0.015 rounded.
        let line = LineInput(quantity: dec("1"), unitPrice: aud("0.05"), taxRate: gst10)
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: [line, line, line])
        #expect(totals.tax == aud("0.03"))
    }

    @Test func `inclusive totals equal the amounts entered`() throws {
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .inclusive, lines: [
            LineInput(quantity: dec("1"), unitPrice: aud("99.99"), taxRate: gst10),
            LineInput(quantity: dec("2"), unitPrice: aud("11.00"), taxRate: gst10),
        ])
        #expect(totals.total == aud("121.99"))
        #expect(totals.tax == aud("11.09"))
        #expect(totals.subtotal == aud("110.90"))
    }

    @Test func `multi-part rates list each part (Quebec)`() throws {
        let totals = try InvoiceTotals(currency: .cad, amountsAre: .exclusive, lines: [
            LineInput(quantity: dec("1"), unitPrice: cad("100.00"), taxRate: quebec),
            LineInput(
                quantity: dec("1"),
                unitPrice: cad("200.00"),
                taxRate: TaxRateParts(name: "GST", percent: dec("5")),
            ),
        ])
        #expect(totals.taxLines == [
            TaxLine(name: "GST", percent: dec("5"), amount: cad("15.00")),
            TaxLine(name: "QST", percent: dec("9.975"), amount: cad("9.98")),
        ])
        #expect(totals.total == cad("324.98"))
    }

    @Test func `no tax invoice has no tax lines`() throws {
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .noTax, lines: [
            LineInput(quantity: dec("1"), unitPrice: aud("100.00"), taxRate: gst10)
        ])
        #expect(totals.taxLines.isEmpty)
        #expect(totals.total == aud("100.00"))
    }

    @Test func `zero quantity lines add nothing`() throws {
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: [
            LineInput(quantity: dec("0"), unitPrice: aud("100.00"), taxRate: gst10),
            LineInput(quantity: dec("1"), unitPrice: aud("10.00"), taxRate: gst10),
        ])
        #expect(totals.subtotal == aud("10.00"))
        #expect(totals.total == aud("11.00"))
    }

    @Test func `tax is the sum of the tax lines`() throws {
        let totals = try InvoiceTotals(currency: .cad, amountsAre: .inclusive, lines: [
            LineInput(quantity: dec("1"), unitPrice: cad("114.98"), taxRate: quebec)
        ])
        #expect(totals.tax == totals.taxLines.reduce(cad("0")) { $0 + $1.amount })
        #expect(totals.total == totals.subtotal + totals.tax)
    }

    @Test func `a line in another currency is refused`() {
        #expect(throws: InvoiceTotals.Error.mixedCurrencies) {
            try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: [
                LineInput(quantity: dec("1"), unitPrice: aud("10.00"), taxRate: gst10),
                LineInput(quantity: dec("1"), unitPrice: gbp("10.00"), taxRate: vat20),
            ])
        }
    }
}
