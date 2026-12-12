import Foundation
@testable import InvoiceKit
import Testing

struct InvoiceStatusTests {
    @Test func `an invoice never sent is a draft`() {
        let status = InvoiceStatus(
            sentAt: nil,
            paidAt: nil,
            voidedAt: nil,
            dueDate: day("2026-12-21"),
            today: day("2026-12-13"),
            calendar: sydney,
        )
        #expect(status == .draft)
    }

    @Test func `a sent invoice before its due date is sent`() {
        let status = InvoiceStatus(
            sentAt: day("2026-12-07"),
            paidAt: nil,
            voidedAt: nil,
            dueDate: day("2026-12-21"),
            today: day("2026-12-13"),
            calendar: sydney,
        )
        #expect(status == .sent)
    }

    @Test(arguments: [
        ("2026-12-21T00:01", InvoiceStatus.sent),
        ("2026-12-21T23:59", .sent),
        ("2026-12-22T00:00", .overdue),
        ("2027-01-15T09:00", .overdue),
    ])
    func `a sent invoice turns overdue the day after it is due`(now: String, expected: InvoiceStatus) {
        let status = InvoiceStatus(
            sentAt: day("2026-12-07"),
            paidAt: nil,
            voidedAt: nil,
            dueDate: day("2026-12-21"),
            today: sydneyTime(now),
            calendar: sydney,
        )
        #expect(status == expected)
    }

    @Test func `a paid invoice is paid even after its due date`() {
        let status = InvoiceStatus(
            sentAt: day("2026-12-07"),
            paidAt: day("2026-12-28"),
            voidedAt: nil,
            dueDate: day("2026-12-21"),
            today: day("2027-01-15"),
            calendar: sydney,
        )
        #expect(status == .paid)
    }

    @Test func `a voided invoice is void, never overdue`() {
        let status = InvoiceStatus(
            sentAt: day("2026-12-07"),
            paidAt: nil,
            voidedAt: day("2026-12-23"),
            dueDate: day("2026-12-21"),
            today: day("2027-01-15"),
            calendar: sydney,
        )
        #expect(status == .void)
    }

    static let allowedActions: [(InvoiceStatus, Set<InvoiceAction>)] = [
        (.draft, [.markSent, .delete]),
        (.sent, [.markNotSent, .markPaid, .void]),
        (.overdue, [.markNotSent, .markPaid, .void]),
        (.paid, [.markUnpaid]),
        (.void, []),
    ]

    @Test(arguments: allowedActions)
    func `each status offers only its actions`(status: InvoiceStatus, allowed: Set<InvoiceAction>) {
        #expect(Set(InvoiceAction.allCases.filter(status.allows)) == allowed)
    }
}
