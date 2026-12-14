@testable import InvoiceKit
import Testing

struct InvoiceFilterTests {
    @Test func `each chip keeps its statuses, and void shows under All only`() {
        let all: [InvoiceStatus] = [.draft, .sent, .overdue, .paid, .void]
        #expect(all.filter(InvoiceFilter.all.includes) == all)
        #expect(all.filter(InvoiceFilter.draft.includes) == [.draft])
        #expect(all.filter(InvoiceFilter.unpaid.includes) == [.sent, .overdue])
        #expect(all.filter(InvoiceFilter.paid.includes) == [.paid])
    }

    @Test func `the chips come in the board's order`() {
        #expect(InvoiceFilter.allCases == [.all, .draft, .unpaid, .paid])
    }
}
