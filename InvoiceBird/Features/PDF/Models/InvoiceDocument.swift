import Foundation
import InvoiceKit

/// Everything an invoice's PDF prints, worked out from the invoice before anything is drawn (DESIGN.md, PDF;
/// board PDF). A sent invoice prints what was frozen when it was sent: its template, colour and client details.
/// Empty fields are left out, never printed as blanks.
struct InvoiceDocument {
    struct Business {
        let name: String
        let logo: Data?
        /// The address on one line, then email, phone, website and the tax ID with its label.
        let lines: [String]
    }

    struct Party {
        let name: String
        let lines: [String]
    }

    struct Line {
        let description: String
        let quantity: String
        let rate: String
        /// The line's rate name for the tax column ("GST", "GST free", "GST + PST"); empty without a rate.
        let tax: String
        let amount: String
    }

    struct Row {
        let label: String
        let amount: String
    }

    let template: InvoiceTemplate
    /// Already made readable on white paper.
    let accent: AccentColor
    let paperSize: PaperSize
    /// "TAX INVOICE" or "INVOICE".
    let title: String
    let number: String
    let business: Business
    let billTo: Party
    let issued: String
    let due: String
    let amountDue: String
    /// The invoice's currency, named once by the amounts ("Total AUD"), which print with its short symbol.
    let currencyCode: String
    /// The tax column's heading, the country's tax word; nil (no column) on an invoice with no tax.
    let taxColumn: String?
    let lines: [Line]
    /// "Amounts are exclusive of tax" or "… inclusive …"; nil with no tax.
    let amountsNote: String?
    let subtotal: String
    /// "GST 10% on $1,800.00", one per rate part.
    let taxRows: [Row]
    let total: String
    let payment: String?
    let notes: String?
    let isVoid: Bool

    @MainActor
    init(
        invoice: Invoice,
        settings: BusinessProfile,
        calendar: Calendar = .current,
        locale: Locale = .current,
        isPremium: Bool = Plan.isPremium,
        look override: InvoiceLook? = nil,
    ) throws {
        let totals = try invoice.totals()
        let sent = invoice.sentWith
        let country = CountryTax(countryCode: settings.countryCode)
        let date = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: locale, calendar: calendar)
        let hasTax = invoice.amountsAre != .noTax

        // A draft prints its choice on Premium and Classic in its colour on the free plan; a sent one prints what
        // froze.
        // `override` is the Invoice Template screen's preview of a template and colour not yet chosen.
        let look = override
            ?? sent.map { InvoiceLook(template: InvoiceTemplate(id: $0.templateID), accentColor: $0.accentColor) }
            ?? invoice.draftLook(settings: settings, isPremium: isPremium)
        template = look.template
        accent = look.accent.printable
        paperSize = settings.paperSize
        title = country.documentTitle(registered: !settings.notRegistered).uppercased()
        number = invoice.number
        business = Business(
            name: settings.name,
            logo: settings.logoProcessedData,
            lines: Self.businessLines(settings, country: country),
        )
        billTo = Self.billTo(invoice, snapshot: sent?.client, businessCountry: settings.countryCode)
        issued = invoice.issueDate.formatted(date)
        due = invoice.dueDate.formatted(date)
        amountDue = totals.total.textBesideCode(locale: locale)
        currencyCode = totals.currency.code
        taxColumn = hasTax ? country.taxWord : nil
        lines = invoice.sortedItems.map { item in
            Line(
                description: item.itemDescription,
                quantity: item.quantity.formatted(.number.locale(locale)),
                rate: Money(item.unitPrice, currency: totals.currency).textBesideCode(locale: locale),
                tax: hasTax ? item.taxParts?.displayName ?? "" : "",
                amount: Money.lineAmount(quantity: item.quantity, unitPrice: item.unitPrice, currency: totals.currency)
                    .textBesideCode(locale: locale),
            )
        }
        amountsNote = switch invoice.amountsAre {
        case .exclusive: String(localized: "Amounts are exclusive of tax")
        case .inclusive: String(localized: "Amounts are inclusive of tax")
        case .noTax: nil
        }
        subtotal = totals.subtotal.textBesideCode(locale: locale)
        taxRows = hasTax ? totals.taxLines.map { line in
            let rate = "\(line.name) \(TaxRateParts.percentText(line.percent))"
            return Row(
                label: String(localized: "\(rate) on \(line.taxableAmount.textBesideCode(locale: locale))"),
                amount: line.amount.textBesideCode(locale: locale),
            )
        } : []
        total = totals.total.textBesideCode(locale: locale)
        payment = settings.paymentDetails.nilIfBlank
        notes = invoice.notes.nilIfBlank
        isVoid = invoice.voidedAt != nil
    }

    /// "12 King St, Sydney NSW 2000", then "hello@… · 0400 … · fengdesign.com.au · ABN 12 345 678 901".
    @MainActor
    private static func businessLines(_ settings: BusinessProfile, country: CountryTax) -> [String] {
        let address = settings.address?
            .formatted(businessCountryCode: settings.countryCode)
            .split(separator: "\n")
            .joined(separator: ", ")
        let taxID = settings.taxID?.nilIfBlank.map { "\(country.taxIDLabel) \($0)" }
        let contact = [settings.email, settings.phone, settings.website, taxID]
            .compactMap { $0?.nilIfBlank }
            .joined(separator: " · ")
        return [address, contact].compactMap { $0?.nilIfBlank }
    }

    /// From the frozen snapshot on a sent invoice, else the client as they are now: the company, then the
    /// contact, email, address and tax ID (labelled for the client's country, else the business's).
    @MainActor
    private static func billTo(_ invoice: Invoice, snapshot: ClientSnapshot?, businessCountry: String) -> Party {
        let client = snapshot ?? invoice.client.map(ClientSnapshot.init(of:))
        let addressLines = client?.address?
            .formatted(businessCountryCode: businessCountry)
            .split(separator: "\n")
            .map(String.init) ?? []
        let taxCountry = client?.address?.countryCode?.nilIfBlank ?? businessCountry
        let taxID = client?.taxID?.nilIfBlank.map { "\(CountryTax(countryCode: taxCountry).taxIDLabel) \($0)" }
        let lines = [client?.contactName, client?.email] + addressLines.map(Optional.some) + [taxID]
        return Party(name: client?.name ?? "", lines: lines.compactMap { $0?.nilIfBlank })
    }
}
