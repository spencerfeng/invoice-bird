@testable import InvoiceKit
import Testing

struct InvoiceSummaryTests {
    @Test func `outstanding is sent and overdue, overdue is overdue, drafts are counted, void counts nowhere`() {
        let summary = InvoiceSummary([
            InvoiceAmount(status: .sent, total: aud("2580")),
            InvoiceAmount(status: .sent, total: aud("4850")),
            InvoiceAmount(status: .overdue, total: aud("1200")),
            InvoiceAmount(status: .draft, total: aud("680")),
            InvoiceAmount(status: .paid, total: aud("3150")),
            InvoiceAmount(status: .void, total: aud("999")),
        ])
        #expect(summary.outstanding == [aud("8630")])
        #expect(summary.overdue == [aud("1200")])
        #expect(summary.drafts == 1)
    }

    @Test func `outstanding and overdue count their invoices, whatever the currency`() {
        let summary = InvoiceSummary([
            InvoiceAmount(status: .sent, total: aud("2580")),
            InvoiceAmount(status: .sent, total: gbp("300")),
            InvoiceAmount(status: .overdue, total: aud("1200")),
            InvoiceAmount(status: .draft, total: aud("680")),
            InvoiceAmount(status: .paid, total: aud("3150")),
            InvoiceAmount(status: .void, total: aud("999")),
        ])
        #expect(summary.outstandingCount == 3)
        #expect(summary.overdueCount == 1)
        #expect(InvoiceSummary([]).outstandingCount == 0)
    }

    @Test func `each currency keeps its own figure`() {
        let summary = InvoiceSummary([
            InvoiceAmount(status: .overdue, total: gbp("300")),
            InvoiceAmount(status: .sent, total: aud("100")),
            InvoiceAmount(status: .overdue, total: aud("50")),
        ])
        #expect(summary.outstanding == [aud("150"), gbp("300")])
        #expect(summary.overdue == [aud("50"), gbp("300")])
        #expect(InvoiceSummary([]).outstanding.isEmpty)
    }
}
