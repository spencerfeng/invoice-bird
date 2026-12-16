import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// The free plan's counter (DESIGN.md, Free and Premium): this month's counted invoice ids in iCloud's key-value
/// store and the Keychain, so a deleted invoice still counts and the count survives a reinstall.
@MainActor
struct FreeInvoiceCounterTests {
    private let today = day(2026, 12, 17)

    private func invoice(in store: ModelContainer, madeOn made: Date) -> Invoice {
        let invoice = Invoice(number: "INV-1", currencyCode: "AUD", issueDate: made, dueDate: made)
        invoice.createdAt = made
        store.mainContext.insert(invoice)
        return invoice
    }

    @Test func `a recorded invoice still counts after it's deleted`() throws {
        let store = try emptyStore()
        let counter = FreeInvoiceCounter(stores: [MemoryCountStore()], calendar: sydney)
        let made = invoice(in: store, madeOn: today)
        counter.record(made)
        #expect(counter.used(in: store.mainContext, today: today) == 1)

        store.mainContext.delete(made)
        #expect(counter.used(in: store.mainContext, today: today) == 1, "deleting never gives the slot back")
    }

    @Test func `after a reinstall the count comes back from iCloud or the Keychain, merged`() throws {
        let iCloud = MemoryCountStore()
        let keychain = MemoryCountStore()
        let before = try emptyStore()
        let phone = FreeInvoiceCounter(stores: [iCloud, keychain], calendar: sydney)
        phone.record(invoice(in: before, madeOn: today))

        // Reinstalled: an empty store, iCloud off, only the Keychain remembers.
        let after = try emptyStore()
        let reinstalled = FreeInvoiceCounter(stores: [MemoryCountStore(), keychain], calendar: sydney)
        #expect(reinstalled.used(in: after.mainContext, today: today) == 1)

        // Another device added one in iCloud: both count, and both stores get the union.
        let other = FreeInvoiceCounter(stores: [iCloud], calendar: sydney)
        other.record(invoice(in: after, madeOn: today))
        let merged = FreeInvoiceCounter(stores: [iCloud, keychain], calendar: sydney)
        let empty = try emptyStore()
        #expect(merged.used(in: empty.mainContext, today: today) == 2)
        merged.record(invoice(in: empty, madeOn: today))
        #expect(FreeInvoiceCounter(stores: [keychain], calendar: sydney).used(in: empty.mainContext, today: today) == 3)
    }

    @Test func `invoices already in the store this month count without being recorded`() throws {
        let store = try emptyStore()
        _ = invoice(in: store, madeOn: today)
        _ = invoice(in: store, madeOn: day(2026, 11, 30))
        let counter = FreeInvoiceCounter(stores: [MemoryCountStore()], calendar: sydney)
        #expect(counter.used(in: store.mainContext, today: today) == 1)
    }

    @Test func `invoices made before counting began are recorded at launch and stay counted once deleted`() throws {
        let store = try emptyStore()
        let earlier = invoice(in: store, madeOn: today)
        _ = invoice(in: store, madeOn: day(2026, 11, 30))
        let keychain = MemoryCountStore()
        let counter = FreeInvoiceCounter(stores: [keychain], calendar: sydney)

        counter.recordInvoicesMadeThisMonth(in: store.mainContext, today: today)
        store.mainContext.delete(earlier)
        #expect(counter.used(in: store.mainContext, today: today) == 1, "deleting never gives the slot back")

        let reinstalled = FreeInvoiceCounter(stores: [keychain], calendar: sydney)
        let empty = try emptyStore()
        #expect(reinstalled.used(in: empty.mainContext, today: today) == 1, "and it's in the stores")
    }

    @Test func `the free plan makes 2 new invoices a month; Premium is never stopped`() throws {
        let store = try emptyStore()
        let counter = FreeInvoiceCounter(stores: [MemoryCountStore()], calendar: sydney)
        counter.record(invoice(in: store, madeOn: today))
        #expect(counter.allowsNewInvoice(in: store.mainContext, today: today, isPremium: false))

        counter.record(invoice(in: store, madeOn: today))
        #expect(counter.allowsNewInvoice(in: store.mainContext, today: today, isPremium: false) == false)
        #expect(counter.allowsNewInvoice(in: store.mainContext, today: today, isPremium: true))
        #expect(counter.allowsNewInvoice(in: store.mainContext, today: day(2027, 1, 1), isPremium: false))
    }

    @Test func `with iCloud off, the Keychain's count still stops a third invoice after a reinstall`() throws {
        let keychain = MemoryCountStore()
        let before = try emptyStore()
        let phone = FreeInvoiceCounter(stores: [MemoryCountStore(), keychain], calendar: sydney)
        phone.record(invoice(in: before, madeOn: today))
        phone.record(invoice(in: before, madeOn: today))

        let reinstalled = FreeInvoiceCounter(stores: [MemoryCountStore(), keychain], calendar: sydney)
        let empty = try emptyStore()
        #expect(reinstalled.allowsNewInvoice(in: empty.mainContext, today: today, isPremium: false) == false)
    }

    @Test func `saving keeps what another device wrote before this one heard about it`() throws {
        let store = try emptyStore()
        let iCloud = MemoryCountStore()
        let phone = FreeInvoiceCounter(stores: [iCloud], calendar: sydney)
        let iPad = FreeInvoiceCounter(stores: [iCloud], calendar: sydney)
        iPad.record(invoice(in: store, madeOn: today))

        phone.record(invoice(in: store, madeOn: today))
        let empty = try emptyStore()
        #expect(FreeInvoiceCounter(stores: [iCloud], calendar: sydney).used(in: empty.mainContext, today: today) == 2)
    }

    @Test func `a count changed in iCloud by another device is merged in`() throws {
        let store = try emptyStore()
        let iCloud = MemoryCountStore()
        let counter = FreeInvoiceCounter(stores: [iCloud, MemoryCountStore()], calendar: sydney)
        counter.record(invoice(in: store, madeOn: today))

        var elsewhere = FreeInvoiceCount()
        elsewhere.record(UUID(), madeAt: today, calendar: sydney)
        iCloud.save(elsewhere.data)
        counter.storesChanged()
        let empty = try emptyStore()
        #expect(counter.used(in: empty.mainContext, today: today) == 2)
    }
}
