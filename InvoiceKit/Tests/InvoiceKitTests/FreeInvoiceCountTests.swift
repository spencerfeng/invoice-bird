import Foundation
@testable import InvoiceKit
import Testing

/// The free plan's monthly cap (DESIGN.md, Free and Premium): 2 new invoices a calendar month, counted by invoice
/// id when made, so deleting one never gives the slot back.
struct FreeInvoiceCountTests {
    private let first = UUID()
    private let second = UUID()

    @Test func `two new invoices a month are free, and the third needs Premium`() {
        var count = FreeInvoiceCount()
        let today = sydneyTime("2026-12-17T10:00")
        #expect(count.used(today: today, calendar: sydney) == 0)
        #expect(count.allowsNew(today: today, calendar: sydney))

        count.record(first, madeAt: today, calendar: sydney)
        count.record(first, madeAt: today, calendar: sydney)
        #expect(count.used(today: today, calendar: sydney) == 1, "one invoice counts once")

        count.record(second, madeAt: today, calendar: sydney)
        #expect(count.used(today: today, calendar: sydney) == 2)
        #expect(count.allowsNew(today: today, calendar: sydney) == false)
    }

    @Test func `a new calendar month in the user's time zone starts again at none`() {
        var count = FreeInvoiceCount()
        // 11:30 pm on 30 November in Sydney is already December in UTC; it counts for November.
        count.record(first, madeAt: sydneyTime("2026-11-30T23:30"), calendar: sydney)
        count.record(second, madeAt: sydneyTime("2026-11-30T23:45"), calendar: sydney)
        #expect(count.used(today: sydneyTime("2026-11-30T23:59"), calendar: sydney) == 2)
        #expect(count.used(today: sydneyTime("2026-12-01T00:00"), calendar: sydney) == 0)

        count.record(UUID(), madeAt: sydneyTime("2026-12-01T09:00"), calendar: sydney)
        #expect(count.used(today: sydneyTime("2026-12-01T09:00"), calendar: sydney) == 1, "November's are gone")
    }

    @Test func `an invoice from an earlier month leaves a newer month's count alone`() {
        // Another device, a time zone ahead, has already counted December; this one is still in November.
        var count = FreeInvoiceCount()
        count.record(first, madeAt: sydneyTime("2026-12-01T09:00"), calendar: sydney)
        count.record(second, madeAt: sydneyTime("2026-12-01T09:30"), calendar: sydney)

        count.record(UUID(), madeAt: sydneyTime("2026-11-30T20:00"), calendar: sydney)
        #expect(count.used(today: sydneyTime("2026-12-01T10:00"), calendar: sydney) == 2)
    }

    @Test func `counts from two devices merge as a union, and a newer month wins`() {
        let december = sydneyTime("2026-12-10T10:00")
        var phone = FreeInvoiceCount()
        phone.record(first, madeAt: december, calendar: sydney)
        var iPad = FreeInvoiceCount()
        iPad.record(first, madeAt: december, calendar: sydney)
        iPad.record(second, madeAt: december, calendar: sydney)

        #expect(phone.merged(with: iPad).used(today: december, calendar: sydney) == 2)
        #expect(iPad.merged(with: phone) == phone.merged(with: iPad))

        var november = FreeInvoiceCount()
        november.record(UUID(), madeAt: sydneyTime("2026-11-20T10:00"), calendar: sydney)
        #expect(november.merged(with: iPad) == iPad)
        #expect(iPad.merged(with: november) == iPad)
        #expect(iPad.merged(with: FreeInvoiceCount()) == iPad)
    }

    @Test func `the count is stored as data and read back; unreadable data is no count`() {
        var count = FreeInvoiceCount()
        count.record(first, madeAt: sydneyTime("2026-12-10T10:00"), calendar: sydney)
        #expect(FreeInvoiceCount(data: count.data) == count)
        #expect(FreeInvoiceCount(data: Data("not a count".utf8)) == nil)
    }
}
