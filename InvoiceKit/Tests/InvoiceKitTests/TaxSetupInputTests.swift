import Foundation
@testable import InvoiceKit
import Testing

struct TaxSetupInputTests {
    @Test func `not registered finishes setup with no rates`() {
        var input = TaxSetupInput(rates: [TaxRateInput(name: "GST", percent: "")])
        input.notRegistered = true
        #expect(input.validated(locale: australia).result == .notRegistered)
    }

    @Test func `complete rates are saved in the order typed`() {
        var input = TaxSetupInput(rates: [
            TaxRateInput(name: "VAT", percent: "20"),
            TaxRateInput(name: "Zero-rated", percent: "0"),
        ])
        input.amountsAre = .inclusive
        let expected = TaxSetupInput.Result.rates(
            [TaxRateParts(name: "VAT", percent: dec("20")), TaxRateParts(name: "Zero-rated", percent: dec("0"))],
            amountsAre: .inclusive,
        )
        #expect(input.validated(locale: australia).result == expected)
    }

    @Test(arguments: [[TaxRateInput(name: "GST", percent: "")], []])
    func `setup can't finish without a complete rate`(rates: [TaxRateInput]) {
        let validation = TaxSetupInput(rates: rates).validated(locale: australia)
        #expect(validation.result == nil)
        #expect(validation.missing == .rate)
    }

    static let rowsWithAProblem: [[TaxRateInput]] = [
        [TaxRateInput(name: "GST", percent: "110")],
        [TaxRateInput(name: "GST", percent: "10"), TaxRateInput(name: "", percent: "0")],
        [TaxRateInput(name: "GST", percent: "10"), TaxRateInput(name: "GST free", percent: "abc")],
    ]

    @Test(arguments: rowsWithAProblem)
    func `a rate with a problem must be fixed before finishing`(rates: [TaxRateInput]) {
        let validation = TaxSetupInput(rates: rates).validated(locale: australia)
        #expect(validation.result == nil)
        #expect(validation.missing == .fixRate)
    }

    @Test func `a two-part rate is saved with both parts (Canada)`() {
        var gstPlusPST = TaxRateInput(name: "GST", percent: "5")
        gstPlusPST.secondPart = TaxRateInput.Part(name: "PST", percent: "7")
        let input = TaxSetupInput(rates: [gstPlusPST, TaxRateInput(name: "Zero-rated", percent: "0")])

        let expected = TaxSetupInput.Result.rates([
            TaxRateParts(components: [
                TaxComponent(name: "GST", percent: dec("5")),
                TaxComponent(name: "PST", percent: dec("7")),
            ]),
            TaxRateParts(name: "Zero-rated", percent: dec("0")),
        ], amountsAre: .exclusive)
        #expect(input.validated(locale: Locale(identifier: "en_CA")).result == expected)
    }

    @Test func `a second part still waiting for its rate holds setup back`() {
        var gstPlusPST = TaxRateInput(name: "GST", percent: "5")
        gstPlusPST.secondPart = TaxRateInput.Part(name: "PST", percent: "")
        let input = TaxSetupInput(rates: [gstPlusPST, TaxRateInput(name: "Zero-rated", percent: "0")])

        let validation = input.validated(locale: Locale(identifier: "en_CA"))
        #expect(validation.result == nil)
        #expect(validation.missing == .rateFor("PST"))
    }

    // MARK: Every row needs a name and a %, or is removed

    @Test func `a named row without a rate holds setup back`() {
        let input = TaxSetupInput(rates: [
            TaxRateInput(name: "GST", percent: "10"),
            TaxRateInput(name: "GST free", percent: ""),
        ])
        let validation = input.validated(locale: australia)
        #expect(validation.result == nil)
        #expect(validation.missing == .rateFor("GST free"))
    }

    @Test func `the first rate can't be skipped, so it stays the default`() {
        let input = TaxSetupInput(rates: [
            TaxRateInput(name: "GST", percent: ""),
            TaxRateInput(name: "GST free", percent: "0"),
        ])
        let validation = input.validated(locale: australia)
        #expect(validation.result == nil)
        #expect(validation.missing == .rateFor("GST"))
    }

    @Test func `a rate whose second part is filled still needs its own rate`() {
        var gstPlusPST = TaxRateInput(name: "GST", percent: "")
        gstPlusPST.secondPart = TaxRateInput.Part(name: "PST", percent: "7")
        let validation = TaxSetupInput(rates: [TaxRateInput(name: "Zero-rated", percent: "0"), gstPlusPST])
            .validated(locale: Locale(identifier: "en_CA"))
        #expect(validation.result == nil)
        #expect(validation.missing == .rateFor("GST"))
    }

    @Test func `an empty extra row must be filled in or removed`() {
        let input = TaxSetupInput(rates: [
            TaxRateInput(name: "GST", percent: "10"),
            TaxRateInput(name: " ", percent: ""),
        ])
        let validation = input.validated(locale: australia)
        #expect(validation.result == nil)
        #expect(validation.missing == .emptyRow)
    }

    @Test func `not registered finishes even with rows that have problems`() {
        var input = TaxSetupInput(rates: [
            TaxRateInput(name: "", percent: "110"),
            TaxRateInput(name: "GST free", percent: ""),
        ])
        input.notRegistered = true
        #expect(input.validated(locale: australia).result == .notRegistered)
    }
}
