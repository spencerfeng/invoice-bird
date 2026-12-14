import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct InvoiceModelTests {
    @Test func `a stored invoice's status comes from its dates`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let invoice = sampleInvoice(in: store)
        invoice.sentAt = day(2026, 12, 7)

        #expect(invoice.status(today: day(2026, 12, 21), calendar: sydney) == .sent)
        #expect(invoice.status(today: day(2026, 12, 22), calendar: sydney) == .overdue)
    }

    @Test func `a draft can be marked sent but not voided`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        let invoice = sampleInvoice(in: store)
        store.mainContext.insert(profile)

        #expect(throws: Invoice.ActionError.notAllowed(.void)) { try invoice.void(at: day(2026, 12, 8)) }
        #expect(throws: Invoice.ActionError.notAllowed(.markPaid)) { try invoice.markPaid(on: day(2026, 12, 8)) }
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)
        #expect(invoice.sentAt == day(2026, 12, 7))
    }

    @Test func `marking paid then unpaid returns the invoice to sent`() throws {
        let store = try emptyStore()
        let (_, invoice) = try sentInvoice(in: store)

        try invoice.markPaid(on: day(2026, 12, 20))
        #expect(invoice.status(today: day(2026, 12, 20), calendar: sydney) == .paid)
        #expect(invoice.paidAt == day(2026, 12, 20))

        try invoice.markUnpaid()
        #expect(invoice.paidAt == nil)
        #expect(invoice.status(today: day(2026, 12, 20), calendar: sydney) == .sent)
    }

    @Test func `a voided invoice stays void`() throws {
        let store = try emptyStore()
        let (_, invoice) = try sentInvoice(in: store)

        try invoice.void(at: day(2026, 12, 23))
        #expect(invoice.status(today: day(2027, 1, 15), calendar: sydney) == .void)
        #expect(throws: Invoice.ActionError.notAllowed(.markPaid)) { try invoice.markPaid(on: day(2026, 12, 24)) }
        #expect(throws: Invoice.ActionError.notAllowed(.markNotSent)) { try invoice.markNotSent() }
        #expect(invoice.sentAt == day(2026, 12, 7))
    }

    @Test func `sending on Premium freezes the client's details, the template and the colour`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let profile = BusinessProfile(name: "Incremental Digital")
        profile.templateID = "modern"
        profile.accentColor = "#0F766E"
        let client = Client(name: "Northwind Studio")
        client.email = "billing@northwind.example"
        client.contactName = "Ava Chen"
        client.taxID = "51 824 753 556"
        client.address = PostalAddress(
            street: "12 Harbour Street",
            city: "Surry Hills",
            state: "NSW",
            postcode: "2010",
            countryCode: "AU",
        )
        let invoice = sampleInvoice(in: store)
        context.insert(profile)
        context.insert(client)
        invoice.client = client

        try invoice.markSent(at: day(2026, 12, 7), settings: profile, isPremium: true)
        client.name = "Northwind Studio Pty Ltd"
        client.contactName = "Sam Lee"
        client.taxID = nil
        client.address?.street = "1 New Street"
        profile.templateID = "bold"
        profile.accentColor = "#B91C1C"

        #expect(invoice.sentWith?.client?.name == "Northwind Studio")
        #expect(invoice.sentWith?.client?.email == "billing@northwind.example")
        #expect(invoice.sentWith?.client?.contactName == "Ava Chen")
        #expect(invoice.sentWith?.client?.taxID == "51 824 753 556")
        #expect(invoice.sentWith?.client?.address?.street == "12 Harbour Street")
        #expect(invoice.sentWith?.templateID == "modern")
        #expect(invoice.sentWith?.accentColor == "#0F766E")
    }

    @Test func `on Premium, an invoice's own template wins over Settings when it is sent`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)
        let invoice = sampleInvoice(in: store)
        profile.templateID = "classic"
        invoice.templateID = "elegant"

        try invoice.markSent(at: day(2026, 12, 7), settings: profile, isPremium: true)
        #expect(invoice.sentWith?.templateID == "elegant")
    }

    @Test func `marking not sent releases the frozen details`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        let client = Client(name: "Northwind Studio")
        let invoice = sampleInvoice(in: store)
        store.mainContext.insert(profile)
        store.mainContext.insert(client)
        invoice.client = client
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)
        #expect(invoice.sentWith?.client != nil)

        try invoice.markNotSent()
        #expect(invoice.sentWith == nil)
    }

    @Test func `only a draft can be deleted`() throws {
        let store = try emptyStore()
        let (_, sent) = try sentInvoice(in: store)
        let draft = sampleInvoice("INV-0043", in: store)

        #expect(throws: Invoice.ActionError.notAllowed(.delete)) { try sent.delete(from: store.mainContext) }
        try draft.delete(from: store.mainContext)
        #expect(try store.mainContext.fetch(FetchDescriptor<Invoice>()).map(\.number) == ["INV-0042"])
    }

    /// A profile and an invoice sent on 7 Dec 2026, due 21 Dec, in `store`.
    private func sentInvoice(in store: ModelContainer) throws -> (BusinessProfile, Invoice) {
        let profile = BusinessProfile(name: "Incremental Digital")
        let invoice = sampleInvoice(in: store)
        store.mainContext.insert(profile)
        try invoice.markSent(at: day(2026, 12, 7), settings: profile)
        return (profile, invoice)
    }
}
