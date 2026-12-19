@testable import InvoiceKit
import Testing

struct InvoiceFilterTests {
    @Test func `each chip keeps its statuses, and paid and void show under All only`() {
        let all: [InvoiceStatus] = [.draft, .sent, .overdue, .paid, .void]
        #expect(all.filter(InvoiceFilter.all.includes) == all)
        #expect(all.filter(InvoiceFilter.draft.includes) == [.draft])
        #expect(all.filter(InvoiceFilter.unpaid.includes) == [.sent, .overdue])
        #expect(all.filter(InvoiceFilter.overdue.includes) == [.overdue])
    }

    @Test func `the chips are All, Draft, Unpaid and Overdue, with no Paid chip`() {
        #expect(InvoiceFilter.allCases == [.all, .draft, .unpaid, .overdue])
    }
}
