/// The Invoices list's chips (board Invoices): All, Draft, Unpaid, Paid. Void invoices show under All only.
public enum InvoiceFilter: Hashable, Sendable, CaseIterable {
    case all, draft, unpaid, paid

    public func includes(_ status: InvoiceStatus) -> Bool {
        switch self {
        case .all: true
        case .draft: status == .draft
        case .unpaid: status == .sent || status == .overdue
        case .paid: status == .paid
        }
    }
}
