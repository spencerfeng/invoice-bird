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
            TaxLine(name: "GST", percent: dec("10"), amount: aud("12.00"), taxableAmount: aud("120.00")),
            TaxLine(name: "GST free", percent: dec("0"), amount: aud("0.00"), taxableAmount: aud("50.00")),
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
        #expect(totals.subtotal == aud("121.99"))
    }

    /// QuickBooks style (Spencer, 2026-12-23): the lines as shown add up to the subtotal.
    @Test func `an inclusive subtotal includes tax and equals the total, with mixed lines`() throws {
        let lines = [
            LineInput(quantity: dec("10"), unitPrice: aud("100.00"), taxRate: gst10),
            LineInput(quantity: dec("1"), unitPrice: aud("128.00"), taxRate: gstFree),
            LineInput(quantity: dec("1"), unitPrice: aud("120.00"), taxRate: nil),
        ]
        let inclusive = try InvoiceTotals(currency: .aud, amountsAre: .inclusive, lines: lines)
        #expect(inclusive.subtotal == aud("1248.00"))
        #expect(inclusive.total == aud("1248.00"))
        #expect(inclusive.taxLines == [
            TaxLine(name: "GST", percent: dec("10"), amount: aud("90.91"), taxableAmount: aud("909.09")),
            TaxLine(name: "GST free", percent: dec("0"), amount: aud("0"), taxableAmount: aud("128.00")),
        ])

        let exclusive = try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: lines)
        #expect(exclusive.subtotal == aud("1248.00"))
        #expect(exclusive.total == aud("1348.00"))
        let noTax = try InvoiceTotals(currency: .aud, amountsAre: .noTax, lines: lines)
        #expect(noTax.subtotal == aud("1248.00"))
        #expect(noTax.total == aud("1248.00"))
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
            TaxLine(name: "GST", percent: dec("5"), amount: cad("15.00"), taxableAmount: cad("300.00")),
            TaxLine(name: "QST", percent: dec("9.975"), amount: cad("9.98"), taxableAmount: cad("100.00")),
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
        #expect(totals.tax == cad("14.98"))
        #expect(totals.subtotal == cad("114.98"))
        #expect(totals.total == cad("114.98"), "the tax is already in the subtotal")
    }

    @Test func `a line in another currency is refused`() {
        #expect(throws: InvoiceTotals.Error.mixedCurrencies) {
            try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: [
                LineInput(quantity: dec("1"), unitPrice: aud("10.00"), taxRate: gst10),
                LineInput(quantity: dec("1"), unitPrice: gbp("10.00"), taxRate: vat20),
            ])
        }
    }

    // MARK: Taxable amount ("GST 10% on $1,500.00" on the PDF)

    @Test func `each tax line carries the before-tax amount it was charged on`() throws {
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: [
            LineInput(quantity: dec("1"), unitPrice: aud("1000.00"), taxRate: gst10),
            LineInput(quantity: dec("2"), unitPrice: aud("250.00"), taxRate: gst10),
            LineInput(quantity: dec("1"), unitPrice: aud("500.00"), taxRate: gstFree),
        ])
        #expect(totals.taxLines == [
            TaxLine(name: "GST", percent: dec("10"), amount: aud("150.00"), taxableAmount: aud("1500.00")),
            TaxLine(name: "GST free", percent: dec("0"), amount: aud("0.00"), taxableAmount: aud("500.00")),
        ])
    }

    @Test func `taxable amount is summed, not worked back from rounded tax`() throws {
        // Three 5c lines: tax rounds to 1c each, 3c in all. 3c / 10% would claim 30c; the lines add up to 15c.
        let line = LineInput(quantity: dec("1"), unitPrice: aud("0.05"), taxRate: gst10)
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .exclusive, lines: [line, line, line])
        #expect(totals.taxLines.map(\.taxableAmount) == [aud("0.15")])
    }

    @Test func `each part of a two-part rate is charged on its own lines`() throws {
        let totals = try InvoiceTotals(currency: .cad, amountsAre: .exclusive, lines: [
            LineInput(quantity: dec("1"), unitPrice: cad("2000.00"), taxRate: quebec),
            LineInput(quantity: dec("1"), unitPrice: cad("500.00"), taxRate: quebec),
            LineInput(
                quantity: dec("1"),
                unitPrice: cad("200.00"),
                taxRate: TaxRateParts(name: "GST", percent: dec("5")),
            ),
        ])
        #expect(totals.taxLines == [
            TaxLine(name: "GST", percent: dec("5"), amount: cad("135.00"), taxableAmount: cad("2700.00")),
            TaxLine(name: "QST", percent: dec("9.975"), amount: cad("249.38"), taxableAmount: cad("2500.00")),
        ])
        #expect(totals.total == cad("3084.38"))
    }

    @Test func `inclusive tax is charged on the amount before tax`() throws {
        let totals = try InvoiceTotals(currency: .aud, amountsAre: .inclusive, lines: [
            LineInput(quantity: dec("1"), unitPrice: aud("1100.00"), taxRate: gst10)
        ])
        #expect(totals.taxLines == [
            TaxLine(name: "GST", percent: dec("10"), amount: aud("100.00"), taxableAmount: aud("1000.00"))
        ])
    }
}
