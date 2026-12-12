import Foundation
@testable import Invoice_Bird
import SwiftData
import Testing

@MainActor
struct InvoiceNumberingModelTests {
    @Test func `new invoices are numbered in order and a deleted number is never reused`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let profile = BusinessProfile(name: "Incremental Digital")
        context.insert(profile)

        let first = try Invoice.makeNew(in: context, settings: profile, today: day(2026, 12, 7))
        let second = try Invoice.makeNew(in: context, settings: profile, today: day(2026, 12, 7))
        #expect([first.number, second.number] == ["INV-0001", "INV-0002"])

        context.delete(second)
        try context.save()
        let third = try Invoice.makeNew(in: context, settings: profile, today: day(2026, 12, 8))
        #expect(third.number == "INV-0003")
    }

    @Test func `a hand-typed higher number moves the count on`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let profile = BusinessProfile(name: "Incremental Digital")
        context.insert(profile)

        let first = try Invoice.makeNew(in: context, settings: profile, today: day(2026, 12, 7))
        first.number = "INV-0042"
        try context.save()
        let next = try Invoice.makeNew(in: context, settings: profile, today: day(2026, 12, 7))
        #expect(next.number == "INV-0043")
    }

    @Test func `a corrupted next number is reported, not guessed`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        profile.nextInvoiceNumber = "abc"
        store.mainContext.insert(profile)
        #expect(throws: Invoice.NewInvoiceError.invalidNextNumber("abc")) {
            try Invoice.makeNew(in: store.mainContext, settings: profile, today: day(2026, 12, 7))
        }
    }

    @Test func `a new invoice starts from the business's settings`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        profile.currencyCode = "AUD"
        profile.defaultAmountsAre = .inclusive
        profile.defaultTermsDays = 14
        store.mainContext.insert(profile)

        let invoice = try Invoice.makeNew(
            in: store.mainContext,
            settings: profile,
            today: day(2026, 12, 7),
            calendar: sydney,
        )
        #expect(invoice.currencyCode == "AUD")
        #expect(invoice.amountsAre == .inclusive)
        #expect(invoice.issueDate == day(2026, 12, 7))
        #expect(invoice.dueDate == day(2026, 12, 21))
    }

    @Test func `a business not registered for tax starts invoices with no tax`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        profile.defaultAmountsAre = .exclusive
        profile.notRegistered = true
        store.mainContext.insert(profile)

        let invoice = try Invoice.makeNew(
            in: store.mainContext,
            settings: profile,
            today: day(2026, 12, 7),
            calendar: sydney,
        )
        #expect(invoice.amountsAre == .noTax)
    }

    @Test func `a hand-typed number stays used after that invoice is deleted`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let profile = BusinessProfile(name: "Incremental Digital")
        context.insert(profile)

        let invoice = try Invoice.makeNew(in: context, settings: profile, today: day(2026, 12, 7))
        invoice.renumber(to: "INV-0042", settings: profile)
        context.delete(invoice)
        try context.save()

        let next = try Invoice.makeNew(in: context, settings: profile, today: day(2026, 12, 8))
        #expect(next.number == "INV-0043")
    }

    @Test func `creating an invoice saves the moved counter at once`() throws {
        let store = try diskStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)
        try store.mainContext.save()

        _ = try Invoice.makeNew(in: store.mainContext, settings: profile, today: day(2026, 12, 7))

        let saved = try #require(try ModelContext(store).fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(saved.nextInvoiceNumber == "0002")
    }

    @Test func `each invoice has its own ID that survives a save`() throws {
        let store = try diskStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)
        let first = try Invoice.makeNew(in: store.mainContext, settings: profile, today: day(2026, 12, 7))
        let second = try Invoice.makeNew(in: store.mainContext, settings: profile, today: day(2026, 12, 7))
        #expect(first.id != second.id)

        let saved = try ModelContext(store).fetch(FetchDescriptor<Invoice>())
        #expect(Set(saved.map(\.id)) == [first.id, second.id])
    }

    @Test func `a new invoice counts as edited when it is made`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        store.mainContext.insert(profile)
        let invoice = try Invoice.makeNew(in: store.mainContext, settings: profile, today: day(2026, 12, 7))
        #expect(invoice.updatedAt == day(2026, 12, 7))
    }
}
