/// Wording for the setup's tax step (boards OnboardTax, OnboardTaxFilled, OnboardTaxCA, OnboardTaxUnreg,
/// OnboardTaxError), worded for the country.
public extension CountryTax {
    /// "Set up the GST you charge. You can change it any time in Settings."
    var setupSubtitle: String {
        String(
            localized: "Set up the \(taxWordInSentence) you charge. You can change it any time in Settings.",
            bundle: .module,
            comment: "Setup's tax step, under the heading; the tax's name, such as GST",
        )
    }

    /// Shown in place of the rates when the business doesn't charge tax.
    var notRegisteredNote: String {
        isRegistrationBased
            ? String(
                localized: "Invoices won't show \(taxWordInSentence). If you register later, turn this off in Settings › Tax and add your rate.", // swiftlint:disable:this line_length
                bundle: .module,
                comment: "Setup's tax step, when the business isn't registered; the tax's name, such as GST",
            )
            : String(
                localized: "Invoices won't show \(taxWordInSentence). If you start charging it, turn this off in Settings › Tax and add your rate.", // swiftlint:disable:this line_length
                bundle: .module,
                comment: "Setup's tax step, when the business doesn't charge tax; the tax's name, such as sales tax",
            )
    }

    /// Under the rates. Never suggests a rate (DESIGN.md) and always ends by pointing to the tax office.
    var ratesHelp: String {
        let middle = secondPartHelp ?? String(
            localized: "Add more if some items use a different rate, like 0%.",
            bundle: .module,
            comment: "Setup's tax step, under the rates",
        )
        return String(
            localized: "Enter the rate you charge. \(middle) Not sure? Check with your tax office or accountant.",
            bundle: .module,
            comment: "Setup's tax step, under the rates; the middle is a sentence about adding more rates",
        )
    }

    /// The rates section's heading: "Your rate" for one, "Your rates" for more.
    static func ratesHeading(count: Int) -> String {
        count == 1
            ? String(localized: "Your rate", bundle: .module, comment: "Setup's tax step, heading for one rate")
            : String(localized: "Your rates", bundle: .module, comment: "Setup's tax step, heading for more rates")
    }

    /// Placeholder in a rate's empty name field.
    var rateNamePlaceholder: String {
        String(
            localized: "Name, e.g. \(suggestedRateName)",
            bundle: .module,
            comment: "Placeholder in a rate's empty name field; a rate name, such as GST",
        )
    }

    /// Under a rate's name when a % is typed but the name is blank.
    var rateNameMissingMessage: String {
        String(
            localized: "Give this rate a name, like \(suggestedRateName).",
            bundle: .module,
            comment: "Under a rate with a % but no name; a rate name, such as GST",
        )
    }

    /// The Tax row on "You're All Set" when the business doesn't charge tax.
    var notRegisteredSummary: String {
        switch family {
        case .gst: String(localized: "Not registered for GST", bundle: .module, comment: "Setup's summary, the Tax row")
        case .vat: String(localized: "Not VAT registered", bundle: .module, comment: "Setup's summary, the Tax row")
        case .salesTax, .generic: String(localized: "No tax", bundle: .module, comment: "Setup's summary, the Tax row")
        }
    }
}
