/// Home's tiles: Outstanding, Overdue and Drafts, over all time. Amounts are per currency, since an invoice keeps the
/// currency it was made in; the counts take every currency. Void invoices count in none of them.
public struct InvoiceSummary: Hashable, Sendable {
    /// Sent and overdue invoices: what clients owe.
    public let outstanding: [Money]
    /// The overdue part of that.
    public let overdue: [Money]
    /// How many invoices make up `outstanding`.
    public let outstandingCount: Int
    /// How many invoices make up `overdue`.
    public let overdueCount: Int
    public let drafts: Int

    public init(_ amounts: [InvoiceAmount]) {
        let owed: (InvoiceStatus) -> Bool = { $0 == .sent || $0 == .overdue }
        let late: (InvoiceStatus) -> Bool = { $0 == .overdue }
        outstanding = InvoiceAmount.totals(amounts, where: owed)
        overdue = InvoiceAmount.totals(amounts, where: late)
        outstandingCount = amounts.count { owed($0.status) }
        overdueCount = amounts.count { late($0.status) }
        drafts = amounts.count { $0.status == .draft }
    }
}
