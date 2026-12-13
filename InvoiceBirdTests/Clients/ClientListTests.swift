import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct ClientListTests {
    @discardableResult
    private func client(
        _ name: String,
        email: String? = nil,
        archived: Bool = false,
        in store: ModelContainer,
    ) -> Client {
        let client = Client(name: name)
        client.email = email
        client.isArchived = archived
        store.mainContext.insert(client)
        return client
    }

    @Test func `the list and the New invoice picker show active clients by name, without archived ones`() throws {
        let store = try emptyStore()
        client("Okafor Legal", in: store)
        client("bright Path Co.", in: store)
        client("Old Mate Pty", archived: true, in: store)
        client("Harbor & Pine", in: store)

        let active = try store.mainContext.fetch(Client.active)

        #expect(active.map(\.name) == ["bright Path Co.", "Harbor & Pine", "Okafor Legal"])
    }

    @Test func `archived clients have their own list, by name`() throws {
        let store = try emptyStore()
        client("Okafor Legal", archived: true, in: store)
        client("Harbor & Pine", in: store)
        client("Bright Path Co.", archived: true, in: store)

        let archived = try store.mainContext.fetch(Client.archived)

        #expect(archived.map(\.name) == ["Bright Path Co.", "Okafor Legal"])
    }

    @Test func `search matches the name, contact or email, ignoring case and accents`() throws {
        let store = try emptyStore()
        let harbor = client("Harbor & Pine", email: "accounts@harborpine.example", in: store)
        let cafe = client("Café Lumen", email: "hello@lumen.example", in: store)
        cafe.contactName = "Ana Silva"
        let clients = [harbor, cafe]

        #expect(ClientList(clients: clients, today: day(2026, 12, 30), calendar: sydney, search: "  ").rows
            .map(\.name) == [
                "Harbor & Pine",
                "Café Lumen",
            ])
        #expect(ClientList(clients: clients, today: day(2026, 12, 30), calendar: sydney, search: "cafe").rows
            .map(\.name) == ["Café Lumen"])
        #expect(ClientList(clients: clients, today: day(2026, 12, 30), calendar: sydney, search: "HARBORPINE").rows
            .map(\.name) == ["Harbor & Pine"])
        #expect(ClientList(clients: clients, today: day(2026, 12, 30), calendar: sydney, search: "silva").rows
            .map(\.name) == ["Café Lumen"])
        #expect(ClientList(clients: clients, today: day(2026, 12, 30), calendar: sydney, search: "zzz").rows.isEmpty)
    }

    @Test func `a row shows the client's initials and what they owe as of today`() throws {
        let store = try emptyStore()
        let harbor = client("Harbor & Pine", in: store)
        let overdue = sampleInvoice("INV-0001", in: store) // due 21 Dec 2026
        overdue.addLine(LineItem(itemDescription: "Design", quantity: 1, unitPrice: 1200, taxRate: nil))
        overdue.sentAt = day(2026, 12, 7)
        overdue.client = harbor
        let draft = sampleInvoice("INV-0002", in: store)
        draft.addLine(LineItem(itemDescription: "Logo", quantity: 1, unitPrice: 300, taxRate: nil))
        draft.client = harbor

        let row = try #require(ClientList(clients: [harbor], today: day(2026, 12, 30), calendar: sydney, search: "")
            .rows.first)

        let aud = try #require(Currency(code: "AUD"))
        #expect(row.initials == "HP")
        #expect(row.balance.owed == [Money(1200, currency: aud)])
        #expect(row.balance.tone == .overdue)
        #expect(row.balance.count == .overdue(1))
    }

    @Test func `a row's action: delete with no invoices, archive with some, unarchive when archived`() throws {
        let store = try emptyStore()
        let lumen = client("Lumen Coffee", in: store)
        let northwind = client("Northwind Studio", in: store)
        sampleInvoice(in: store).client = northwind
        let okafor = client("Okafor Legal", archived: true, in: store)
        sampleInvoice("INV-0050", in: store).client = okafor

        #expect(lumen.listAction == .delete)
        #expect(northwind.listAction == .archive(invoiceCount: 1))
        #expect(okafor.listAction == .unarchive)
    }

    @Test func `unarchiving puts a client back in the list and the picker`() throws {
        let store = try emptyStore()
        let okafor = client("Okafor Legal", archived: true, in: store)
        sampleInvoice(in: store).client = okafor

        try okafor.perform(.unarchive, in: store.mainContext)

        #expect(try store.mainContext.fetch(Client.active).map(\.name) == ["Okafor Legal"])
        #expect(try store.mainContext.fetch(Client.archived).isEmpty)
    }

    @Test func `a client with invoices is never deleted, so no invoice loses its client`() throws {
        let store = try emptyStore()
        let northwind = client("Northwind Studio", in: store)
        sampleInvoice(in: store).client = northwind

        try northwind.perform(.delete, in: store.mainContext)

        #expect(try store.mainContext.fetch(Client.active).map(\.name) == ["Northwind Studio"])
    }

    @Test func `the amount reads like the board, joining currencies, and shows zero in your currency`() throws {
        let aud = try #require(Currency(code: "AUD"))
        let eur = try #require(Currency(code: "EUR"))
        let australia = Locale(identifier: "en_AU")

        #expect(ClientList
            .amountText([Money(4850, currency: aud)], yourCurrency: aud, locale: australia) == "$4,850.00")
        #expect(ClientList.amountText(
            [Money(1200, currency: aud), Money(300, currency: eur)], yourCurrency: aud, locale: australia,
        ) == "$1,200.00 + EUR\u{00A0}300.00") // a no-break space, so EUR stays with its amount
        #expect(ClientList.amountText([], yourCurrency: aud, locale: australia) == "$0.00")
        #expect(ClientList.amountText([], yourCurrency: nil, locale: australia).isEmpty)
    }

    @Test func `your own currency comes first when a client owes in several`() throws {
        let aud = try #require(Currency(code: "AUD"))
        let gbp = try #require(Currency(code: "GBP"))
        let britain = Locale(identifier: "en_GB")

        let text = ClientList.amountText(
            [Money(100, currency: aud), Money(300, currency: gbp)],
            yourCurrency: gbp,
            locale: britain,
        )

        #expect(text == "£300.00 + A$100.00")
    }
}
