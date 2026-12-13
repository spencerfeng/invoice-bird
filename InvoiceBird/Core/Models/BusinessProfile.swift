import Foundation
import InvoiceKit
import SwiftData

extension SchemaV1 {
    /// The user's own business and their settings for new invoices. There is one.
    @Model
    final class BusinessProfile {
        // MARK: Business

        var name: String = ""
        var email: String?
        var phone: String?
        var website: String?
        var address: PostalAddress?
        /// Printed with the country's label: ABN, VAT number, GST number, EIN.
        var taxID: String?
        /// Bank, account name, BSB / IBAN and account number, as the user typed them for the PDF.
        var paymentDetails: String = ""

        // MARK: Logo (kept as the original plus the crop, so it can be adjusted again)

        @Attribute(.externalStorage) var logoOriginalData: Data?
        var logoCrop: LogoCrop?
        @Attribute(.externalStorage) var logoProcessedData: Data?
        /// The Adjust logo sheet's two switches, both on by default, kept so it reopens as the user left it.
        var logoRemovesBackground: Bool = true
        var logoAutoTrims: Bool = true

        // MARK: Region

        /// ISO 3166 code from the iPhone's region, changeable in setup and Your business.
        var countryCode: String = ""
        /// ISO 4217 default for new invoices. Each invoice keeps its own.
        var currencyCode: String = ""
        var paperSize: PaperSize = PaperSize.a4 // swiftlint:disable:this redundant_type_annotation

        // MARK: Invoices

        /// Invoice numbers are prefix + next number, e.g. "INV-" + "0001". The next number is digits as typed
        /// (leading zeros kept) and moves on every time an invoice is created.
        var numberPrefix: String = "INV-"
        var nextInvoiceNumber: String = "0001"
        var defaultAmountsAre: AmountsAre = AmountsAre.exclusive // swiftlint:disable:this redundant_type_annotation
        /// Payment terms: new invoices are due this many days after their issue date.
        var defaultTermsDays: Int = 14
        /// "I'm not registered for GST": new invoices default to No tax and tax rows are hidden.
        var notRegistered: Bool = false
        /// The rate new lines start with. Chosen only in Settings > Tax.
        var defaultTaxRate: TaxRate?

        // MARK: PDF and sending

        /// The PDF template for new invoices: "classic", "modern", "minimal", "bold", "elegant" or "compact".
        var templateID: String = "classic"
        /// Hex colour for the PDF accent, e.g. "#0F766E". Nil is Ink, the free plan's black.
        var accentColor: String?
        /// Remembered choice from the Send sheet. Nil asks each time.
        var sendMethod: SendMethod?

        /// When first-launch setup was finished. Nil while setup is still running, so the app can reopen at the
        /// step it was left on.
        var setupFinishedAt: Date?

        var createdAt: Date = Date.now // swiftlint:disable:this redundant_type_annotation

        init(name: String) {
            self.name = name
        }
    }
}

typealias BusinessProfile = SchemaV1.BusinessProfile

enum PaperSize: String, Codable, CaseIterable {
    case a4
    case letter

    /// What the paper size starts as for a business in `countryCode`: Letter in the US and Canada, A4 elsewhere.
    /// The user can change it in Settings.
    static func `default`(forCountry countryCode: String) -> PaperSize {
        ["US", "CA"].contains(countryCode.uppercased()) ? .letter : .a4
    }
}

enum SendMethod: String, Codable {
    /// Mail composer inside the app, PDF attached.
    case appleMail
    /// The share sheet, for Gmail, Outlook and the rest.
    case otherApp
}

/// The part of the original logo image that is used, as fractions of its width and height (0 to 1).
struct LogoCrop: Codable, Hashable {
    var x: Double
    var y: Double
    var width: Double
    var height: Double
}
