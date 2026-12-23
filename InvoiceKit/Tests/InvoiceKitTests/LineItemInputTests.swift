import Foundation
@testable import InvoiceKit
import Testing

struct LineItemInputTests {
    private let australia = Locale(identifier: "en_AU")

    private func check(
        _ description: String = "Revisions",
        name: String = "",
        quantity: String = "3",
        price: String = "95",
    ) -> LineItemInput.Validation {
        LineItemInput(name: name, description: description, quantity: quantity, unitPrice: price)
            .validated(currency: aud("0").currency, locale: australia)
    }

    @Test func `a complete line gives its quantity and price`() {
        let line = check().line
        #expect(line?.quantity == 3)
        #expect(line?.unitPrice == aud("95"))
    }

    @Test func `empty fields are unfinished, not errors`() {
        let blank = check("  ", quantity: "", price: "")
        #expect(blank.line == nil)
        #expect(blank.labelMissing)
        #expect(blank.quantityProblem == nil)
        #expect(blank.priceProblem == nil)
    }

    @Test(arguments: [
        ("abc", LineItemInput.QuantityProblem.notANumber),
        ("0", .notPositive),
        ("-1", .notPositive),
        ("1.2345", .tooManyDecimals),
    ])
    func `a quantity must be a positive number with up to 3 decimals`(
        quantity: String,
        problem: LineItemInput.QuantityProblem,
    ) {
        #expect(check(quantity: quantity).quantityProblem == problem)
        #expect(check(quantity: quantity).line == nil)
    }

    @Test(arguments: [
        ("$95", LineItemInput.PriceProblem.notANumber),
        ("-5", .negative),
        ("0.12345", .tooManyDecimals),
    ])
    func `a unit price must be zero or more with up to 4 decimals`(price: String, problem: LineItemInput.PriceProblem) {
        #expect(check(price: price).priceProblem == problem)
    }

    @Test func `quantities can be fractional and prices free`() {
        #expect(check(quantity: "1.5", price: "0").line?.quantity == Decimal(string: "1.5"))
        #expect(check(price: "0.1250").line?.unitPrice == aud("0.125"))
    }

    @Test(arguments: [("Logo design", ""), ("", "Two concepts"), ("Logo design", "Two concepts")])
    func `a name or a description is enough`(name: String, description: String) {
        let checked = check(description, name: name)
        #expect(!checked.labelMissing)
        #expect(checked.line != nil)
    }

    @Test func `a blank name and a blank description are not enough`() {
        let checked = check(" \n", name: "  ")
        #expect(checked.labelMissing)
        #expect(checked.line == nil)
    }

    @Test func `the numbers are there before the description, for the live amounts`() {
        let untitled = check("", quantity: "3", price: "95")
        #expect(untitled.line == nil)
        #expect(untitled.numbers == LineItemInput.Line(quantity: 3, unitPrice: aud("95")))
        #expect(check(quantity: "abc").numbers == nil)
    }
}
