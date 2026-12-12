import Foundation
@testable import InvoiceKit
import Testing

struct TaxRateInputTests {
    @Test func `a name and a rate make a tax rate`() {
        let input = TaxRateInput(name: "GST", percent: "10")
        #expect(input.validated(locale: australia).parts == TaxRateParts(name: "GST", percent: dec("10")))
    }

    @Test(arguments: [("110", false), ("100.001", false), ("-5", false), ("100", true), ("0", true)])
    func `a rate must be from 0 to 100`(typed: String, valid: Bool) {
        let validation = TaxRateInput(name: "GST", percent: typed).validated(locale: australia)
        #expect((validation.percentProblem == .outOfRange) == !valid)
        #expect((validation.parts != nil) == valid)
    }

    @Test(arguments: [("9.975", nil), ("9.9751", TaxRateInput.PercentProblem.tooManyDecimals), ("0.125", nil)])
    func `a rate has at most 3 decimals`(typed: String, problem: TaxRateInput.PercentProblem?) {
        let validation = TaxRateInput(name: "QST", percent: typed).validated(locale: australia)
        #expect(validation.percentProblem == problem)
    }

    @Test(arguments: ["abc", "10abc", "1e2", "10%", "1.2.3", "1,5"])
    func `a rate must be a plain number`(typed: String) {
        let validation = TaxRateInput(name: "GST", percent: typed).validated(locale: australia)
        #expect(validation.percentProblem == .notANumber)
        #expect(validation.parts == nil)
    }

    @Test func `the rate follows the region's decimal separator`() {
        let quebec = Locale(identifier: "fr_CA")
        let validation = TaxRateInput(name: "QST", percent: "9,975").validated(locale: quebec)
        #expect(validation.parts == TaxRateParts(name: "QST", percent: dec("9.975")))
    }

    @Test(arguments: ["", "   "])
    func `a rate with a % needs a name`(name: String) {
        let validation = TaxRateInput(name: name, percent: "0").validated(locale: australia)
        #expect(validation.nameMissing)
        #expect(validation.parts == nil)
    }

    @Test func `a name without a % yet is incomplete, not an error`() {
        let validation = TaxRateInput(name: "GST", percent: "").validated(locale: australia)
        #expect(validation.parts == nil)
        #expect(validation.percentProblem == nil)
        #expect(!validation.nameMissing)
    }

    @Test func `the name is trimmed`() {
        let validation = TaxRateInput(name: "  GST ", percent: "10").validated(locale: australia)
        #expect(validation.parts == TaxRateParts(name: "GST", percent: dec("10")))
    }

    // MARK: Second part (Canada, India)

    @Test func `two complete parts make a two-part rate`() {
        var input = TaxRateInput(name: "GST", percent: "5")
        input.secondPart = TaxRateInput.Part(name: "QST", percent: "9.975")
        #expect(input.validated(locale: australia).parts == quebec)
    }

    @Test func `a second part without its % leaves the rate incomplete`() {
        var input = TaxRateInput(name: "GST", percent: "5")
        input.secondPart = TaxRateInput.Part(name: "PST", percent: "")
        let validation = input.validated(locale: australia)
        #expect(validation.parts == nil)
        #expect(validation.secondPart?.percentProblem == nil)
        #expect(validation.secondPart?.nameMissing == false)
    }

    @Test func `a second part's problems show on its own fields`() {
        var input = TaxRateInput(name: "GST", percent: "5")
        input.secondPart = TaxRateInput.Part(name: "", percent: "110")
        let validation = input.validated(locale: australia)
        #expect(validation.parts == nil)
        #expect(validation.percentProblem == nil)
        #expect(validation.secondPart?.percentProblem == .outOfRange)
        #expect(validation.secondPart?.nameMissing == true)
    }
}
