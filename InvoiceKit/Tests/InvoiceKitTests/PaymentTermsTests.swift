import Foundation
@testable import InvoiceKit
import Testing

struct PaymentTermsTests {
    @Test func `the due date is the issue date plus the terms`() {
        let due = PaymentTerms.dueDate(issued: day("2026-12-07"), days: 14, calendar: sydney)
        #expect(sydney.isDate(due, inSameDayAs: day("2026-12-21")))
    }

    @Test func `net days count calendar days, whatever the time of day`() {
        let lateEvening = day("2026-12-07").addingTimeInterval(11 * 3600) // 11 pm
        let earlyMorning = day("2026-12-21").addingTimeInterval(-11 * 3600) // 1 am
        #expect(PaymentTerms.days(issued: lateEvening, due: earlyMorning, calendar: sydney) == 14)
    }

    @Test func `net days count across a daylight saving change`() {
        // Sydney's clocks go back on 5 April 2026.
        #expect(PaymentTerms.days(issued: day("2026-04-01"), due: day("2026-04-15"), calendar: sydney) == 14)
    }

    @Test func `days overdue count from the day after the due date`() {
        let due = day("2026-12-21")
        #expect(PaymentTerms.daysOverdue(due: due, today: day("2026-12-21"), calendar: sydney) == 0)
        #expect(PaymentTerms.daysOverdue(due: due, today: day("2026-12-22"), calendar: sydney) == 1)
        #expect(PaymentTerms.daysOverdue(due: due, today: day("2026-12-30"), calendar: sydney) == 9)
        #expect(PaymentTerms.daysOverdue(due: due, today: day("2026-12-10"), calendar: sydney) == 0)
    }
}
