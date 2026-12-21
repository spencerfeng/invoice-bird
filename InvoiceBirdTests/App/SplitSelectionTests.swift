@testable import Invoice_Bird
import SwiftData
import SwiftUI
import Testing

@MainActor
struct SplitSelectionTests {
    @Test func `nothing is selected at first, so the detail shows the placeholder`() throws {
        let store = try emptyStore()
        let invoices = [sampleInvoice(in: store)]
        let selection = SplitSelection<Invoice>()

        #expect(selection.model(in: invoices) == nil)
        #expect(selection.stackPath(in: invoices).isEmpty)
    }

    @Test func `the selected invoice is the one shown`() throws {
        let store = try emptyStore()
        let first = sampleInvoice("INV-0001", in: store)
        let second = sampleInvoice("INV-0002", in: store)
        try store.mainContext.save()
        var selection = SplitSelection<Invoice>()

        selection.select(second)
        #expect(selection.model(in: [first, second]) === second)
        #expect(selection.isSelected(second))
        #expect(!selection.isSelected(first))

        selection.select(first)
        #expect(selection.model(in: [first, second]) === first)
    }

    @Test func `folding pushes the selected invoice, and only that, onto the phone's stack`() throws {
        let store = try emptyStore()
        let invoice = sampleInvoice(in: store)
        try store.mainContext.save()
        var selection = SplitSelection<Invoice>()
        selection.select(invoice)

        #expect(selection.stackPath(in: [invoice]).count == 1)
    }

    @Test func `a deleted invoice is no longer shown, and nothing is pushed when folding`() throws {
        let store = try emptyStore()
        let kept = sampleInvoice("INV-0001", in: store)
        let deleted = sampleInvoice("INV-0002", in: store)
        try store.mainContext.save()
        var selection = SplitSelection<Invoice>()
        selection.select(deleted)

        store.mainContext.delete(deleted)
        try store.mainContext.save()
        let remaining = try store.mainContext.fetch(FetchDescriptor<Invoice>())

        #expect(remaining.map(\.number) == [kept.number])
        #expect(selection.model(in: remaining) == nil)
        #expect(selection.stackPath(in: remaining).isEmpty)
    }

    @Test func `a selection deleted elsewhere, such as on another device, is gone, so the phone's stack closes it`(
    ) throws {
        let store = try emptyStore()
        let kept = sampleInvoice("INV-0001", in: store)
        let deleted = sampleInvoice("INV-0002", in: store)
        try store.mainContext.save()
        var selection = SplitSelection<Invoice>()
        #expect(!selection.isGone(from: [kept, deleted]))
        selection.select(deleted)
        #expect(!selection.isGone(from: [kept, deleted]))

        store.mainContext.delete(deleted)
        try store.mainContext.save()
        let remaining = try store.mainContext.fetch(FetchDescriptor<Invoice>())

        #expect(selection.isGone(from: remaining))
        selection.select(kept)
        #expect(!selection.isGone(from: remaining))
    }

    @Test func `a pushed screen shows its model only while it's still listed, so a deleted one is never read`() throws {
        let store = try emptyStore()
        let kept = sampleInvoice("INV-0001", in: store)
        let deleted = sampleInvoice("INV-0002", in: store)
        try store.mainContext.save()
        #expect([kept, deleted].lists(deleted))

        store.mainContext.delete(deleted)
        try store.mainContext.save()
        let remaining = try store.mainContext.fetch(FetchDescriptor<Invoice>())

        #expect(remaining.lists(kept))
        #expect(!remaining.lists(deleted))
    }

    @Test func `a voided invoice stays selected, showing it as void`() throws {
        let store = try emptyStore()
        let invoice = sampleInvoice(in: store)
        invoice.sentAt = day(2026, 12, 7)
        try store.mainContext.save()
        var selection = SplitSelection<Invoice>()
        selection.select(invoice)

        try invoice.void(at: day(2026, 12, 8))

        #expect(selection.model(in: [invoice]) === invoice)
    }

    @Test func `clearing the selection goes back to the placeholder`() throws {
        let store = try emptyStore()
        let invoice = sampleInvoice(in: store)
        try store.mainContext.save()
        var selection = SplitSelection<Invoice>()
        selection.select(invoice)

        selection.clear()
        #expect(selection.model(in: [invoice]) == nil)
        #expect(selection == SplitSelection<Invoice>())
    }

    @Test func `folding with Archived beside the client list opens Archived on the phone's stack`() throws {
        let store = try emptyStore()
        let client = Client(name: "Bondi Coffee Co")
        store.mainContext.insert(client)
        try store.mainContext.save()
        let selection = SplitSelection<Client>()

        let notShowingArchived: ArchivedClientsRoute? = nil

        #expect(selection.stackPath(in: [client], otherwise: ArchivedClientsRoute()).count == 1)
        #expect(selection.stackPath(in: [client], otherwise: notShowingArchived).isEmpty)
    }

    @Test func `a selected client wins over Archived when folding`() throws {
        let store = try emptyStore()
        let client = Client(name: "Bondi Coffee Co")
        store.mainContext.insert(client)
        try store.mainContext.save()
        var selection = SplitSelection<Client>()
        selection.select(client)

        let path = selection.stackPath(in: [client], otherwise: ArchivedClientsRoute())

        #expect(path.count == 1)
        #expect(path == selection.stackPath(in: [client]))
    }

    @Test func `a client is selected the same way`() throws {
        let store = try emptyStore()
        let client = Client(name: "Bondi Coffee Co")
        store.mainContext.insert(client)
        try store.mainContext.save()
        var selection = SplitSelection<Client>()
        selection.select(client)

        #expect(selection.model(in: [client]) === client)
        #expect(selection.stackPath(in: [client]).count == 1)
    }

    /// Pushing both at once, as the stack replaced the split, sometimes left the invoice's ⋯ stuck as a blank button.
    @Test func `folding with a client's invoice open pushes the client, and the invoice once the client's screen shows`(
    ) throws {
        let store = try emptyStore()
        let client = Client(name: "Bondi Coffee Co")
        store.mainContext.insert(client)
        let invoice = sampleInvoice(in: store)
        invoice.client = client
        try store.mainContext.save()
        var selection = SplitSelection<Client>()
        selection.select(client)
        var open = SplitSelection<Invoice>()
        open.select(invoice)

        let noRoute: ArchivedClientsRoute? = nil
        let fold = selection.fold(in: [client], otherwise: noRoute, then: open, in: [invoice])
        #expect(fold.path.count == 1)
        #expect(fold.next === invoice)
    }

    @Test func `a client's invoice deleted meanwhile leaves just the client on the phone's stack`() throws {
        let store = try emptyStore()
        let client = Client(name: "Bondi Coffee Co")
        store.mainContext.insert(client)
        let invoice = sampleInvoice(in: store)
        try store.mainContext.save()
        var selection = SplitSelection<Client>()
        selection.select(client)
        var open = SplitSelection<Invoice>()
        open.select(invoice)

        let noRoute: ArchivedClientsRoute? = nil
        let fold = selection.fold(in: [client], otherwise: noRoute, then: open, in: [])
        #expect(fold.path.count == 1)
        #expect(fold.next == nil)
    }

    @Test func `with Archived beside the list and no client selected, no invoice is pushed on it`() throws {
        let store = try emptyStore()
        let client = Client(name: "Bondi Coffee Co")
        store.mainContext.insert(client)
        let invoice = sampleInvoice(in: store)
        try store.mainContext.save()
        var open = SplitSelection<Invoice>()
        open.select(invoice)

        let fold = SplitSelection<Client>()
            .fold(in: [client], otherwise: ArchivedClientsRoute(), then: open, in: [invoice])
        #expect(fold.path.count == 1)
        #expect(fold.next == nil)
    }
}
