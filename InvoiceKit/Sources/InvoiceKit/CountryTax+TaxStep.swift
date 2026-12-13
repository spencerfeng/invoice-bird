/// Wording for the setup's tax step (boards OnboardTax, OnboardTaxFilled, OnboardTaxCA, OnboardTaxUnreg,
/// OnboardTaxError), worded for the country.
public extension CountryTax {
    /// "Set up the GST you charge. You can change it any time in Settings."
    var setupSubtitle: String {
        "Set up the \(taxWordInSentence) you charge. You can change it any time in Settings."
    }

    /// Shown in place of the rates when the business doesn't charge tax.
    var notRegisteredNote: String {
        let undo = isRegistrationBased ? "If you register later" : "If you start charging it"
        return "Invoices won't show \(taxWordInSentence). \(undo), turn this off in Settings > Tax and add your rate."
    }

    /// Under the rates. Never suggests a rate (DESIGN.md) and always ends by pointing to the tax office.
    var ratesHelp: String {
        let middle = secondPartHelp ?? "Add more if some items use a different rate, like 0%."
        return "Enter the rate you charge. \(middle) Not sure? Check with your tax office or accountant."
    }

    /// The rates section's heading: "Your rate" for one, "Your rates" for more.
    static func ratesHeading(count: Int) -> String {
        count == 1 ? "Your rate" : "Your rates"
    }

    /// Placeholder in a rate's empty name field.
    var rateNamePlaceholder: String {
        "Name, e.g. \(suggestedRateName)"
    }

    /// Under a rate's name when a % is typed but the name is blank.
    var rateNameMissingMessage: String {
        "Give this rate a name, like \(suggestedRateName)."
    }

    /// The Tax row on "You're all set" when the business doesn't charge tax.
    var notRegisteredSummary: String {
        switch taxWord {
        case "GST": "Not registered for GST"
        case "VAT": "Not VAT registered"
        default: "No tax"
        }
    }
}
