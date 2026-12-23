import Foundation
import InvoiceKit
import SwiftData

/// The first store version, as installed copies up to 2026-12-23 have it. Frozen: these are only the stored properties,
/// and changing one stops those stores opening. The app uses ``SchemaV2``.
///
/// The Codable values inside (``PostalAddress``, ``SentDetails``, `TaxRateParts`…) are shared by every version, so
/// changing one's fields changes this version too: give the new version its own copy instead.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [BusinessProfile.self, Client.self, Invoice.self, LineItem.self, TaxRate.self]
    }

    // swiftlint:disable redundant_type_annotation

    @Model
    final class BusinessProfile {
        var name: String = ""
        var email: String?
        var phone: String?
        var website: String?
        var address: PostalAddress?
        var taxID: String?
        var paymentDetails: String = ""
        @Attribute(.externalStorage) var logoOriginalData: Data?
        var logoCrop: LogoCrop?
        @Attribute(.externalStorage) var logoProcessedData: Data?
        var logoRemovesBackground: Bool = true
        var logoAutoTrims: Bool = true
        var countryCode: String = ""
        var currencyCode: String = ""
        var paperSize: PaperSize = PaperSize.a4
        var numberPrefix: String = "INV-"
        var nextInvoiceNumber: String = "0001"
        var defaultAmountsAre: AmountsAre = AmountsAre.exclusive
        var defaultTermsDays: Int = 14
        var notRegistered: Bool = false
        var defaultTaxRate: TaxRate?
        var templateID: String = "classic"
        var accentColor: String?
        var sendMethod: SendMethod?
        var setupFinishedAt: Date?
        var createdAt: Date = Date.now

        init(name: String) {
            self.name = name
        }
    }

    @Model
    final class Client {
        var name: String = ""
        var contactName: String?
        var email: String?
        var phone: String?
        var address: PostalAddress?
        var taxID: String?
        var notes: String?
        var isArchived: Bool = false
        var createdAt: Date = Date.now
        @Relationship(deleteRule: .nullify, inverse: \Invoice.client)
        var invoices: [Invoice]? = []

        init(name: String) {
            self.name = name
        }
    }

    @Model
    final class Invoice {
        var id: UUID = UUID()
        var number: String = ""
        var currencyCode: String = ""
        var issueDate: Date = Date.now
        var dueDate: Date = Date.now
        var amountsAre: AmountsAre = AmountsAre.exclusive
        var client: Client?
        var templateID: String?
        var sentWith: SentDetails?
        var notes: String = ""
        @Relationship(deleteRule: .cascade, inverse: \LineItem.invoice)
        var items: [LineItem]? = []
        var sentAt: Date?
        var paidAt: Date?
        var voidedAt: Date?
        var createdAt: Date = Date.now
        var updatedAt: Date = Date.now

        init(number: String) {
            self.number = number
        }
    }

    @Model
    final class LineItem {
        var itemDescription: String = ""
        var quantity: Decimal = 1
        var unitPrice: Decimal = 0
        var sortIndex: Int = 0
        var invoice: Invoice?
        var taxRate: TaxRate?
        var frozenTaxParts: TaxRateParts?

        init(itemDescription: String) {
            self.itemDescription = itemDescription
        }
    }

    @Model
    final class TaxRate {
        var name: String = ""
        var percent: Decimal = 0
        var secondPart: TaxComponent?
        var isArchived: Bool = false
        var createdAt: Date = Date.now
        @Relationship(deleteRule: .nullify, inverse: \LineItem.taxRate)
        var lineItems: [LineItem]? = []
        @Relationship(deleteRule: .nullify, inverse: \BusinessProfile.defaultTaxRate)
        var defaultFor: [BusinessProfile]? = []

        init(name: String, percent: Decimal) {
            self.name = name
            self.percent = percent
        }
    }

    // swiftlint:enable redundant_type_annotation
}
