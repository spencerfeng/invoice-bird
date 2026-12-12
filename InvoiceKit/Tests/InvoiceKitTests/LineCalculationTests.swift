import Foundation
@testable import InvoiceKit
import Testing

struct LineCalculationTests {
    // MARK: Australia, GST 10%

    @Test func `AU exclusive adds 10 percent on top`() {
        let line = LineCalculation(quantity: dec("2"), unitPrice: aud("50.00"), taxRate: gst10, amountsAre: .exclusive)
        #expect(line.net == aud("100.00"))
        #expect(line.tax == aud("10.00"))
        #expect(line.gross == aud("110.00"))
        #expect(line.taxLines == [TaxLine(
            name: "GST",
            percent: dec("10"),
            amount: aud("10.00"),
            taxableAmount: aud("100.00"),
        )])
    }

    @Test func `AU inclusive takes one eleventh out`() {
        let line = LineCalculation(quantity: dec("1"), unitPrice: aud("110.00"), taxRate: gst10, amountsAre: .inclusive)
        #expect(line.gross == aud("110.00"))
        #expect(line.tax == aud("10.00"))
        #expect(line.net == aud("100.00"))
    }

    @Test func `AU inclusive rounds the tax and keeps the gross as entered`() {
        let line = LineCalculation(quantity: dec("1"), unitPrice: aud("99.99"), taxRate: gst10, amountsAre: .inclusive)
        #expect(line.gross == aud("99.99"))
        #expect(line.tax == aud("9.09"))
        #expect(line.net == aud("90.90"))
    }

    // MARK: UK, VAT 20%

    @Test func `UK exclusive rounds VAT per line`() {
        let line = LineCalculation(quantity: dec("3"), unitPrice: gbp("33.33"), taxRate: vat20, amountsAre: .exclusive)
        #expect(line.net == gbp("99.99"))
        #expect(line.tax == gbp("20.00"))
        #expect(line.gross == gbp("119.99"))
    }

    @Test(arguments: [("0.03", "0.01"), ("0.09", "0.02"), ("1.23", "0.21"), ("10.29", "1.72")])
    func `UK inclusive rounds an exact half cent up`(gross: String, tax: String) {
        // gross / 6 lands exactly on a half cent, e.g. 0.03 / 6 = 0.005.
        let line = LineCalculation(quantity: dec("1"), unitPrice: gbp(gross), taxRate: vat20, amountsAre: .inclusive)
        #expect(line.tax == gbp(tax))
    }

    @Test func `UK inclusive takes one sixth out`() {
        let line = LineCalculation(quantity: dec("1"), unitPrice: gbp("120.00"), taxRate: vat20, amountsAre: .inclusive)
        #expect(line.tax == gbp("20.00"))
        #expect(line.net == gbp("100.00"))
    }

    // MARK: Exempt and no tax

    @Test(arguments: [AmountsAre.exclusive, .inclusive])
    func `exempt 0 percent shows a zero tax line`(amountsAre: AmountsAre) {
        let line = LineCalculation(
            quantity: dec("1"),
            unitPrice: aud("100.00"),
            taxRate: gstFree,
            amountsAre: amountsAre,
        )
        #expect(line.net == aud("100.00"))
        #expect(line.gross == aud("100.00"))
        #expect(line.taxLines == [
            TaxLine(name: "GST free", percent: dec("0"), amount: aud("0.00"), taxableAmount: aud("100.00"))
        ])
    }

    @Test func `no tax ignores the rate`() {
        let line = LineCalculation(quantity: dec("1"), unitPrice: aud("100.00"), taxRate: gst10, amountsAre: .noTax)
        #expect(line.net == aud("100.00"))
        #expect(line.tax == aud("0"))
        #expect(line.gross == aud("100.00"))
        #expect(line.taxLines.isEmpty)
    }

    @Test func `a line without a rate has no tax`() {
        let line = LineCalculation(quantity: dec("1"), unitPrice: aud("100.00"), taxRate: nil, amountsAre: .exclusive)
        #expect(line.tax == aud("0"))
        #expect(line.gross == aud("100.00"))
        #expect(line.taxLines.isEmpty)
    }

    // MARK: Rounding

    @Test func `half a cent of tax rounds up`() {
        let line = LineCalculation(quantity: dec("1"), unitPrice: aud("0.05"), taxRate: gst10, amountsAre: .exclusive)
        #expect(line.tax == aud("0.01"))
    }

    @Test func `quantity times price rounds before tax`() {
        let line = LineCalculation(quantity: dec("3"), unitPrice: aud("0.335"), taxRate: gst10, amountsAre: .exclusive)
        #expect(line.net == aud("1.01"))
        #expect(line.tax == aud("0.10"))
    }

    @Test func `fractional quantities are allowed`() {
        let line = LineCalculation(
            quantity: dec("1.5"),
            unitPrice: aud("85.00"),
            taxRate: gst10,
            amountsAre: .exclusive,
        )
        #expect(line.net == aud("127.50"))
        #expect(line.tax == aud("12.75"))
    }

    @Test func `negative lines round away from zero`() {
        let line = LineCalculation(quantity: dec("1"), unitPrice: aud("-0.05"), taxRate: gst10, amountsAre: .exclusive)
        #expect(line.tax == aud("-0.01"))
        #expect(line.gross == aud("-0.06"))
    }

    @Test func `yen tax rounds to whole yen`() {
        let line = LineCalculation(quantity: dec("1"), unitPrice: jpy("1234"), taxRate: gst10, amountsAre: .exclusive)
        #expect(line.tax == jpy("123"))
        #expect(line.gross == jpy("1357"))
    }

    @Test func `zero quantity makes a zero line`() {
        let line = LineCalculation(quantity: dec("0"), unitPrice: aud("50.00"), taxRate: gst10, amountsAre: .exclusive)
        #expect(line.net == aud("0"))
        #expect(line.tax == aud("0"))
        #expect(line.gross == aud("0"))
    }

    // MARK: Multi-part rates (Quebec GST 5% + QST 9.975%)

    @Test func `multi-part exclusive rounds each part (Quebec)`() {
        let line = LineCalculation(
            quantity: dec("1"),
            unitPrice: cad("100.00"),
            taxRate: quebec,
            amountsAre: .exclusive,
        )
        #expect(line.taxLines == [
            TaxLine(name: "GST", percent: dec("5"), amount: cad("5.00"), taxableAmount: cad("100.00")),
            TaxLine(name: "QST", percent: dec("9.975"), amount: cad("9.98"), taxableAmount: cad("100.00")),
        ])
        #expect(line.tax == cad("14.98"))
        #expect(line.gross == cad("114.98"))
    }

    @Test func `multi-part sums the rounded parts, not the rounded sum (Quebec)`() {
        // 0.005 and 0.009975 each round to 0.01; rounding their sum (0.014975) would give 0.01.
        let line = LineCalculation(quantity: dec("1"), unitPrice: cad("0.10"), taxRate: quebec, amountsAre: .exclusive)
        #expect(line.tax == cad("0.02"))
    }

    @Test func `multi-part inclusive splits the gross across both parts (Quebec)`() {
        let line = LineCalculation(
            quantity: dec("1"),
            unitPrice: cad("114.98"),
            taxRate: quebec,
            amountsAre: .inclusive,
        )
        #expect(line.taxLines.map(\.amount) == [cad("5.00"), cad("9.98")])
        #expect(line.net == cad("100.00"))
        #expect(line.gross == cad("114.98"))
    }
}
