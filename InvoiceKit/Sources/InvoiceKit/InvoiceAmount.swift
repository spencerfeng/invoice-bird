/// An invoice reduced to what the lists add up: where it stands and its total.
public struct InvoiceAmount: Hashable, Sendable {
    public let status: InvoiceStatus
    public let total: Money

    public init(status: InvoiceStatus, total: Money) {
        self.status = status
        self.total = total
    }

    /// The totals of the invoices whose status passes `include`, one per currency, in currency code order.
    static func totals(_ amounts: [InvoiceAmount], where include: (InvoiceStatus) -> Bool) -> [Money] {
        let kept = amounts.filter { include($0.status) }.map(\.total)
        return Dictionary(grouping: kept, by: \.currency)
            .map { currency, totals in totals.sum(in: currency) }
            .sorted { $0.currency.code < $1.currency.code }
    }
}
