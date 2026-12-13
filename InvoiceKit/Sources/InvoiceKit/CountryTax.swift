import Foundation

/// How tax is worded for a business in one country. Never a rate: the user always enters their own.
public struct CountryTax: Hashable, Sendable {
    /// Uppercase ISO 3166 code, or "" when unknown.
    private let code: String
    private let family: Family

    /// `countryCode` is ISO 3166, in any case. Unknown or missing countries get the generic "Tax" wording.
    public init(countryCode: String?) {
        code = countryCode?.trimmingCharacters(in: .whitespacesAndNewlines).uppercased() ?? ""
        family = Family(code)
    }

    /// The name the first rate starts with in setup; the user can change it. Canada's federal tax is GST even
    /// though the step is headed "Tax"; India's intra-state GST is charged as CGST + SGST.
    public var suggestedRateName: String {
        switch code {
        case "CA": "GST"
        case "IN": "CGST"
        default: taxWord
        }
    }

    /// The name "+ Add a second part" starts with: PST in Canada (users in Quebec or HST provinces change it),
    /// SGST in India. Nil where setup offers no second part.
    public var suggestedSecondPartName: String? {
        switch code {
        case "CA": "PST"
        case "IN": "SGST"
        default: nil
        }
    }

    /// What the business's tax number is called, on Your business and next to it on the PDF.
    public var taxIDLabel: String {
        switch code {
        case "AU": "ABN"
        case "IN": "GSTIN"
        case "CA": "GST/HST number"
        case "AE": "TRN"
        case "US": "EIN"
        default:
            switch family {
            case .gst: "GST number"
            case .vat: "VAT number"
            case .salesTax, .generic: "Tax ID"
            }
        }
    }

    /// The PDF's title for a registered business: "Tax Invoice" where the law requires the words (Australia's
    /// ATO, Singapore's IRAS, the UAE's VAT regulation, Art. 59) or convention expects them (India, whose Rule 46
    /// calls it a tax invoice but doesn't require the heading). Everyone else, and any business not registered
    /// (which mustn't call it a tax invoice), gets "Invoice". New Zealand dropped its requirement on 1 April 2023.
    /// The PDF prints it in capitals.
    public func documentTitle(registered: Bool) -> String {
        registered && ["AU", "SG", "AE", "IN"].contains(code) ? "Tax Invoice" : "Invoice"
    }

    /// Whether the business registers for this tax (GST and VAT countries), rather than simply charging it.
    var isRegistrationBased: Bool {
        family == .gst || family == .vat
    }

    /// The help text's sentence about two-part rates, for the countries where setup offers them.
    var secondPartHelp: String? {
        switch code {
        case "CA": "If you charge GST plus PST or QST, add a second part so each shows as its own line on the invoice."
        case "IN": "If you charge CGST plus SGST, add a second part so each shows as its own line on the invoice."
        default: nil
        }
    }

    /// Whether setup offers "+ Add a second part (e.g. PST/SGST)": Canada (GST + PST or QST) and India
    /// (CGST + SGST). Anyone can make a two-part rate later in Settings > Tax.
    public var offersSecondPart: Bool {
        suggestedSecondPartName != nil
    }

    /// "GST", "VAT", "Sales tax" or "Tax": the heading of the tax step.
    public var taxWord: String {
        switch family {
        case .gst: "GST"
        case .vat: "VAT"
        case .salesTax: "Sales tax"
        case .generic: "Tax"
        }
    }

    /// The tax word inside a sentence ("Set up the GST you charge", "Set up the tax you charge"): acronyms stay
    /// capitalised, "sales tax" and "tax" don't.
    public var taxWordInSentence: String {
        switch family {
        case .gst, .vat: taxWord
        case .salesTax, .generic: taxWord.lowercased()
        }
    }

    /// The checkbox for a business that doesn't charge tax.
    public var notRegisteredLabel: String {
        switch family {
        case .gst: "I'm not registered for GST"
        case .vat: "I'm not VAT registered"
        case .salesTax, .generic: "I don't charge \(taxWordInSentence)"
        }
    }

    /// The "Your prices are usually" choices: "Plus GST" and "Including GST".
    public var pricesPlusLabel: String {
        "Plus \(taxWordInSentence)"
    }

    public var pricesIncludingLabel: String {
        "Including \(taxWordInSentence)"
    }

    /// Countries grouped by the kind of tax they word the same way.
    private enum Family {
        case gst, vat, salesTax, generic

        static let gstCountries: Set = ["AU", "NZ", "SG", "IN"]
        static let vatCountries: Set = [
            "GB", "IE", "ZA", "AE",
            "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU",
            "IT", "LV", "LT", "LU", "MT", "NL", "PL", "PT", "RO", "SK", "SI", "ES", "SE",
        ]

        init(_ code: String) {
            if Self.gstCountries.contains(code) {
                self = .gst
            } else if Self.vatCountries.contains(code) {
                self = .vat
            } else if code == "US" {
                self = .salesTax
            } else {
                self = .generic
            }
        }
    }
}
