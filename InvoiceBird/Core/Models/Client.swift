import Foundation
import SwiftData

extension SchemaV1 {
    @Model
    final class Client {
        /// The company name, printed first under Bill to.
        var name: String = ""
        var contactName: String?
        var email: String?
        var phone: String?
        var address: PostalAddress?
        var taxID: String?
        var notes: String?
        /// Clients with invoices are archived instead of deleted: they leave the list and the picker, and
        /// their invoices stay.
        var isArchived: Bool = false
        var createdAt: Date = Date.now // swiftlint:disable:this redundant_type_annotation

        /// Deleting a client is only offered when this is empty (see DESIGN.md); the rule here just keeps the
        /// store consistent if it ever happens.
        @Relationship(deleteRule: .nullify, inverse: \Invoice.client)
        var invoices: [Invoice]? = []

        init(name: String) {
            self.name = name
        }
    }
}

typealias Client = SchemaV1.Client

/// The client's details as they were when the invoice was sent: everything Bill to prints. A sent invoice
/// reads only this, so editing the client later never changes an invoice they already have.
struct ClientSnapshot: Codable, Hashable {
    var name: String
    var contactName: String?
    var email: String?
    var address: PostalAddress?
    var taxID: String?

    init(of client: Client) {
        name = client.name
        contactName = client.contactName
        email = client.email
        address = client.address
        taxID = client.taxID
    }
}

/// What a sent invoice keeps from the moment it was sent, so later edits to Settings or the client never
/// change an invoice the client already has. Line tax is frozen on each line (`LineItem.frozenTaxParts`).
struct SentDetails: Codable, Hashable {
    /// The template: the invoice's own choice, or Settings' at the time.
    var templateID: String
    /// Settings' accent colour at the time. Nil is Ink.
    var accentColor: String?
    var client: ClientSnapshot?
}
