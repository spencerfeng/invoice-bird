/// The tiles under the Invoices title (board Invoices): Outstanding, Overdue and Drafts. Amounts are per
/// currency, since an invoice keeps the currency it was made in. Void invoices count in none of them.
public struct InvoiceSummary: Hashable, Sendable {
    /// Sent and overdue invoices: what clients owe.
    public let outstanding: [Money]
    /// The overdue part of that.
    public let overdue: [Money]
    public let drafts: Int

    public init(_ amounts: [InvoiceAmount]) {
        outstanding = InvoiceAmount.totals(amounts) { $0 == .sent || $0 == .overdue }
        overdue = InvoiceAmount.totals(amounts) { $0 == .overdue }
        drafts = amounts.count { $0.status == .draft }
    }
}
