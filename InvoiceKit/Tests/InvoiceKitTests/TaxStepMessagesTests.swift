@testable import InvoiceKit
import Testing

struct TaxStepMessagesTests {
    static let footers: [(TaxSetupInput.Missing, String, String)] = [
        (.rate, "AU", "Enter a rate, or turn on “I'm not registered for GST”."),
        (.rate, "CA", "Enter a rate, or turn on “I don't charge tax”."),
        (.fixRate, "AU", "Fix the rate above to continue."),
        (.rateFor("GST free"), "AU", "Add the rate for GST free."),
        (.emptyRow, "AU", "Fill in or remove the empty rate."),
    ]

    @Test(arguments: footers)
    func `the line under Finish says what's missing`(missing: TaxSetupInput.Missing, country: String, line: String) {
        #expect(missing.message(for: CountryTax(countryCode: country)) == line)
    }

    @Test(arguments: [
        (TaxRateInput.PercentProblem.outOfRange, "Enter a rate from 0 to 100%."),
        (.tooManyDecimals, "Use up to 3 decimals."),
        (.notANumber, "Enter the rate as a number, without the % sign."),
    ])
    func `a bad rate says how to fix it`(problem: TaxRateInput.PercentProblem, message: String) {
        #expect(problem.message == message)
    }
}
