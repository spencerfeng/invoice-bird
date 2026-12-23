import Foundation
@testable import InvoiceKit
import Testing

/// Switching Amounts are keeps a line's total by converting its price, as QuickBooks does.
struct PriceConversionTests {
    private func convert(
        _ price: Money,
        quantity: String = "1",
        _ rate: TaxRateParts?,
        from: AmountsAre,
        to: AmountsAre,
    ) -> Money {
        PriceConversion.unitPrice(price, quantity: dec(quantity), taxRate: rate, from: from, to: to)
    }

    private func line(
        _ price: Money,
        _ quantity: String,
        _ rate: TaxRateParts?,
        _ mode: AmountsAre,
    ) -> LineCalculation {
        LineCalculation(quantity: dec(quantity), unitPrice: price, taxRate: rate, amountsAre: mode)
    }

    @Test func `exclusive to inclusive adds the tax to the price`() {
        #expect(convert(aud("40"), gst10, from: .exclusive, to: .inclusive) == aud("44"))
        #expect(convert(aud("33.33"), quantity: "3", gst10, from: .exclusive, to: .inclusive) == aud("36.663"))
        #expect(line(aud("33.33"), "3", gst10, .exclusive).gross == aud("109.99"))
        #expect(line(aud("36.663"), "3", gst10, .inclusive).gross == aud("109.99"))
    }

    @Test(arguments: [("1", "90.91", "90.91", "9.09", "100.00"), ("10", "90.909", "909.09", "90.91", "1000.00")])
    func `inclusive to exclusive matches QuickBooks`(
        quantity: String,
        price: String,
        net: String,
        tax: String,
        gross: String,
    ) {
        let converted = convert(aud("100"), quantity: quantity, gst10, from: .inclusive, to: .exclusive)
        #expect(converted == aud(price))
        let after = line(converted, quantity, gst10, .exclusive)
        #expect(after.net == aud(net))
        #expect(after.tax == aud(tax))
        #expect(after.gross == aud(gross))
    }

    @Test func `seven at 100 dollars including GST stays 700 dollars`() {
        let converted = convert(aud("100"), quantity: "7", gst10, from: .inclusive, to: .exclusive)
        #expect(line(converted, "7", gst10, .exclusive).gross == aud("700.00"))
    }

    @Test func `the price for No tax is the one before tax`() {
        #expect(convert(aud("44"), gst10, from: .inclusive, to: .noTax) == aud("40"))
        #expect(convert(aud("40"), gst10, from: .exclusive, to: .noTax) == aud("40"))
        #expect(convert(aud("40"), gst10, from: .noTax, to: .exclusive) == aud("40"))
        #expect(convert(aud("40"), gst10, from: .noTax, to: .inclusive) == aud("44"))
    }

    @Test(arguments: [AmountsAre.exclusive, .inclusive, .noTax], [AmountsAre.exclusive, .inclusive, .noTax])
    func `a price with no tax or a 0 percent rate never changes, nor any price in its own mode`(
        from: AmountsAre,
        to: AmountsAre,
    ) {
        #expect(convert(aud("0.125"), quantity: "3", nil, from: from, to: to) == aud("0.125"))
        #expect(convert(aud("0.125"), quantity: "3", gstFree, from: from, to: to) == aud("0.125"))
        #expect(convert(aud("0.125"), quantity: "3", gst10, from: from, to: from) == aud("0.125"))
        #expect(convert(aud("0"), gst10, from: from, to: to) == aud("0"))
        #expect(convert(aud("5"), quantity: "0", gst10, from: from, to: to) == aud("5"))
    }

    @Test func `a two-part rate converts with both parts`() {
        #expect(convert(cad("100"), quebec, from: .exclusive, to: .inclusive) == cad("114.98"))
        #expect(convert(cad("114.98"), quebec, from: .inclusive, to: .exclusive) == cad("100"))
    }

    @Test func `yen starts from whole yen and takes decimals only when it must`() {
        #expect(convert(jpy("1000"), gst10, from: .exclusive, to: .inclusive) == jpy("1100"))
        #expect(convert(jpy("100"), quantity: "10", gst10, from: .inclusive, to: .exclusive) == jpy("90.9"))
        #expect(line(jpy("90.9"), "10", gst10, .exclusive).gross == jpy("1000"))
    }

    @Test func `a currency with three decimals starts from three`() throws {
        let kwd = try #require(Currency(code: "KWD"))
        let converted = convert(money("1", kwd), gst10, from: .inclusive, to: .exclusive)
        #expect(converted == money("0.909", kwd))
        #expect(line(converted, "1", gst10, .exclusive).gross == money("1", kwd))
    }

    @Test func `part of an hour keeps its total`() {
        let converted = convert(aud("100"), quantity: "2.5", gst10, from: .inclusive, to: .exclusive)
        #expect(converted == aud("90.908"))
        #expect(line(converted, "2.5", gst10, .exclusive).gross == aud("250.00"))
    }

    @Test func `going inclusive always keeps the total`() {
        for cents in 1 ... 2000 {
            let price = Money(Decimal(cents) / 100, currency: .aud)
            let converted = convert(price, quantity: "7", gst10, from: .exclusive, to: .inclusive)
            let before = line(price, "7", gst10, .exclusive).gross
            #expect(line(converted, "7", gst10, .inclusive).gross == before)
        }
    }

    /// No before-tax amount gives these totals: $54.54 + 10% is $59.99 and $54.55 + 10% is $60.01.
    @Test func `some inclusive totals can't be kept exactly and move by one cent`() {
        let converted = convert(aud("60"), gst10, from: .inclusive, to: .exclusive)
        #expect(converted == aud("54.55"))
        #expect(line(converted, "1", gst10, .exclusive).gross == aud("60.01"))
    }

    /// Four decimals aren't enough for some large quantities.
    @Test func `a large quantity uses four decimals and can be cents out`() {
        let converted = convert(aud("100"), quantity: "1000", gst10, from: .inclusive, to: .exclusive)
        #expect(converted == aud("90.9091"))
        #expect(line(converted, "1000", gst10, .exclusive).gross == aud("100000.01"))
    }
}
