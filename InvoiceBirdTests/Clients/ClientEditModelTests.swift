import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct ClientEditModelTests {
    @Test func `a new client starts empty, in your country, and needs a company name`() throws {
        let store = try emptyStore()
        let model = ClientEditModel(context: store.mainContext, businessCountry: "AU")

        #expect(model.isNew)
        #expect(model.company.isEmpty)
        #expect(model.countryCode == "AU")
        #expect(model.canSave == false)

        model.company = "  "
        #expect(model.canSave == false)
        model.company = "Harbor & Pine"
        #expect(model.canSave)
    }

    @Test func `saving a new client keeps what was typed, trimmed, and leaves blanks empty`() throws {
        let store = try emptyStore()
        let model = ClientEditModel(context: store.mainContext, businessCountry: "AU")
        model.company = " Harbor & Pine "
        model.contact = "Mia Chen"
        model.email = "accounts@harborpine.example "
        model.phone = ""
        model.street = "12 Wharf Rd"
        model.city = "Balmain"
        model.state = "NSW"
        model.postcode = "2041"
        model.taxID = "51 824 753 556"
        model.notes = "  "

        try model.save()

        let saved = try #require(try store.mainContext.fetch(FetchDescriptor<Client>()).first)
        #expect(saved.name == "Harbor & Pine")
        #expect(saved.contactName == "Mia Chen")
        #expect(saved.email == "accounts@harborpine.example")
        #expect(saved.phone == nil)
        #expect(saved.address == PostalAddress(
            street: "12 Wharf Rd", street2: nil, city: "Balmain", state: "NSW", postcode: "2041", countryCode: "AU",
        ))
        #expect(saved.taxID == "51 824 753 556")
        #expect(saved.notes == nil)
    }

    @Test func `editing shows the client's details and saves over them`() throws {
        let store = try emptyStore()
        let client = Client(name: "Harbor & Pine")
        client.email = "accounts@harborpine.example"
        client.address = PostalAddress(city: "Auckland", countryCode: "NZ")
        store.mainContext.insert(client)

        let model = ClientEditModel(context: store.mainContext, client: client, businessCountry: "AU")
        #expect(model.isNew == false)
        #expect(model.company == "Harbor & Pine")
        #expect(model.email == "accounts@harborpine.example")
        #expect(model.city == "Auckland")
        #expect(model.countryCode == "NZ")

        model.company = "Harbor and Pine"
        try model.save()

        let all = try store.mainContext.fetch(FetchDescriptor<Client>())
        #expect(all.map(\.name) == ["Harbor and Pine"])
    }

    @Test func `an email that doesn't look right shows its error after leaving the field and blocks saving`() throws {
        let store = try emptyStore()
        let model = ClientEditModel(context: store.mainContext, businessCountry: "AU")
        model.company = "Harbor & Pine"

        model.email = "accounts@"
        model.emailEdited()
        #expect(model.emailError == nil)
        #expect(model.canSave == false)

        model.leftEmail()
        #expect(model.emailError == "This doesn't look like an email address.")

        model.email = ""
        model.emailEdited()
        #expect(model.emailError == nil)
        #expect(model.canSave)
    }

    @Test func `a client with no invoices can be deleted`() throws {
        let store = try emptyStore()
        let client = Client(name: "Lumen Coffee")
        store.mainContext.insert(client)
        let model = ClientEditModel(context: store.mainContext, client: client, businessCountry: "AU")

        #expect(model.removal == .delete)
        try model.remove()

        #expect(try store.mainContext.fetch(FetchDescriptor<Client>()).isEmpty)
    }

    @Test func `a new client has nothing to remove`() throws {
        let store = try emptyStore()
        #expect(ClientEditModel(context: store.mainContext, businessCountry: "AU").removal == nil)
    }

    @Test func `a client with invoices is archived instead, and their invoices stay theirs`() throws {
        let store = try emptyStore()
        let client = Client(name: "Northwind Studio")
        store.mainContext.insert(client)
        sampleInvoice("INV-0001", in: store).client = client
        sampleInvoice("INV-0002", in: store).client = client
        let model = ClientEditModel(context: store.mainContext, client: client, businessCountry: "AU")

        #expect(model.removal == .archive(invoiceCount: 2))
        try model.remove()

        #expect(client.isArchived)
        #expect(try store.mainContext.fetch(Client.active).isEmpty)
        let invoices = try store.mainContext.fetch(FetchDescriptor<Invoice>())
        #expect(invoices.count == 2)
        #expect(invoices.allSatisfy { $0.client?.name == "Northwind Studio" })
    }

    @Test func `the address labels follow the client's country`() throws {
        let store = try emptyStore()
        let model = ClientEditModel(context: store.mainContext, businessCountry: "AU")
        #expect(model.addressLabels.city == .suburb)
        #expect(model.countryName == "Australia")

        model.countryCode = "US"
        #expect(model.addressLabels.city == .city)
        #expect(model.addressLabels.postcode == .zipCode)
        #expect(model.countryName == "United States")
    }
}
