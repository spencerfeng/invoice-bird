import Foundation

/// How tax is worded for a business in one country. Never a rate: the user always enters their own.
public struct CountryTax: Hashable, Sendable {
    /// Uppercase ISO 3166 code, or "" when unknown.
    private let code: String
    let family: Family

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

    /// The name "+ Add a Second Part" starts with: PST in Canada (users in Quebec or HST provinces change it),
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
        case "AU": String(localized: "ABN", bundle: .module, comment: "Australian Business Number, the tax ID label")
        case "IN": String(localized: "GSTIN", bundle: .module, comment: "India's GST number, the tax ID label")
        case "CA": String(localized: "GST/HST number", bundle: .module, comment: "Canada's tax ID label")
        case "AE": String(
                localized: "TRN",
                bundle: .module,
                comment: "The UAE's Tax Registration Number, the tax ID label",
            )
        case "US": String(
                localized: "EIN",
                bundle: .module,
                comment: "The US Employer Identification Number, the tax ID label",
            )
        default:
            switch family {
            case .gst: String(localized: "GST number", bundle: .module, comment: "The tax ID label in a GST country")
            case .vat: String(localized: "VAT number", bundle: .module, comment: "The tax ID label in a VAT country")
            case .salesTax, .generic: String(
                    localized: "Tax ID",
                    bundle: .module,
                    comment: "The tax ID label elsewhere",
                )
            }
        }
    }

    /// The PDF's title for a registered business: "Tax Invoice" where the law requires the words (Australia's
    /// ATO, Singapore's IRAS, the UAE's VAT regulation, Art. 59) or convention expects them (India, whose Rule 46
    /// calls it a tax invoice but doesn't require the heading). Everyone else, and any business not registered
    /// (which mustn't call it a tax invoice), gets "Invoice". New Zealand dropped its requirement on 1 April 2023.
    /// The PDF prints it in capitals.
    public func documentTitle(registered: Bool) -> String {
        registered && ["AU", "SG", "AE", "IN"].contains(code)
            ? String(localized: "Tax Invoice", bundle: .module, comment: "The PDF's title where the law asks for it")
            : String(localized: "Invoice", bundle: .module, comment: "The PDF's title")
    }

    /// Whether the business registers for this tax (GST and VAT countries), rather than simply charging it.
    var isRegistrationBased: Bool {
        family == .gst || family == .vat
    }

    /// The help text's sentence about two-part rates, for the countries where setup offers them.
    var secondPartHelp: String? {
        switch code {
        case "CA": String(
                localized: "If you charge GST plus PST or QST, add a second part so each shows as its own line on the invoice.", // swiftlint:disable:this line_length
                bundle: .module,
                comment: "Setup's tax step, in Canada",
            )
        case "IN": String(
                localized: "If you charge CGST plus SGST, add a second part so each shows as its own line on the invoice.", // swiftlint:disable:this line_length
                bundle: .module,
                comment: "Setup's tax step, in India",
            )
        default: nil
        }
    }

    /// Whether setup offers "+ Add a Second Part (e.g. PST/SGST)": Canada (GST + PST or QST) and India
    /// (CGST + SGST). Anyone can make a two-part rate later in Settings › Tax.
    public var offersSecondPart: Bool {
        suggestedSecondPartName != nil
    }

    /// "GST", "VAT", "Sales tax" or "Tax": the heading of the tax step.
    public var taxWord: String {
        switch family {
        case .gst: String(localized: "GST", bundle: .module, comment: "The tax's name in GST countries, as a heading")
        case .vat: String(localized: "VAT", bundle: .module, comment: "The tax's name in VAT countries, as a heading")
        case .salesTax: String(
                localized: "Sales tax",
                bundle: .module,
                comment: "The tax's name in the US, as a heading",
            )
        case .generic: String(localized: "Tax", bundle: .module, comment: "The tax's name elsewhere, as a heading")
        }
    }

    /// The tax word inside a sentence ("Set up the GST you charge", "Set up the tax you charge"): acronyms stay
    /// capitalised, "sales tax" and "tax" don't.
    public var taxWordInSentence: String {
        switch family {
        case .gst, .vat: taxWord
        case .salesTax: String(
                localized: "sales tax",
                bundle: .module,
                comment: "The tax's name in the US, inside a sentence: Set up the sales tax you charge",
            )
        case .generic: String(
                localized: "tax",
                bundle: .module,
                comment: "The tax's name elsewhere, inside a sentence: Set up the tax you charge",
            )
        }
    }

    /// The checkbox for a business that doesn't charge tax.
    public var notRegisteredLabel: String {
        switch family {
        case .gst: String(
                localized: "I'm not registered for GST",
                bundle: .module,
                comment: "Setup's tax step, a switch",
            )
        case .vat: String(localized: "I'm not VAT registered", bundle: .module, comment: "Setup's tax step, a switch")
        case .salesTax, .generic: String(
                localized: "I don't charge \(taxWordInSentence)",
                bundle: .module,
                comment: "Setup's tax step, a switch; the tax's name, such as sales tax",
            )
        }
    }

    /// The "Your prices are usually" choices: "Plus GST" and "Including GST".
    public var pricesPlusLabel: String {
        String(
            localized: "Plus \(taxWordInSentence)",
            bundle: .module,
            comment: "How prices are usually written: before tax; the tax's name, such as GST",
        )
    }

    public var pricesIncludingLabel: String {
        String(
            localized: "Including \(taxWordInSentence)",
            bundle: .module,
            comment: "How prices are usually written: with tax in; the tax's name, such as GST",
        )
    }

    /// Countries grouped by the kind of tax they word the same way.
    enum Family {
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
