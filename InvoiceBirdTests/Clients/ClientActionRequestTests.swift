import Foundation
@testable import Invoice_Bird
import SwiftData
import Testing

@MainActor
struct ClientActionRequestTests {
    @Test func `the archive confirmation keeps its words while the dialog closes`() throws {
        let store = try emptyStore()
        let client = Client(name: "Northwind Studio")
        store.mainContext.insert(client)
        sampleInvoice("INV-0001", in: store).client = client
        sampleInvoice("INV-0002", in: store).client = client

        let request = ClientActionRequest(client: client) { action in
            try client.perform(action, in: store.mainContext)
        }
        try request.confirm()

        #expect(client.isArchived)
        #expect(request.title == "Archive Client")
        #expect(request
            .message == "Northwind Studio leaves your client list and the New Invoice picker. Their 2 invoices stay.")
    }

    @Test func `the delete confirmation names the client`() throws {
        let store = try emptyStore()
        let client = Client(name: "Lumen Coffee")
        store.mainContext.insert(client)

        let request = ClientActionRequest(client: client) { _ in }

        #expect(request.title == "Delete Client")
        #expect(request.message == "Delete Lumen Coffee? This can't be undone.")
    }
}
