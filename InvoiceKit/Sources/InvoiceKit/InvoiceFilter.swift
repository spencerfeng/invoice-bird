/// The Invoices list's chips: All, Draft, Unpaid, Overdue (no Paid chip, decided 2026-12-20). Paid and void invoices
/// show under All only.
public enum InvoiceFilter: Hashable, Sendable, CaseIterable {
    case all, draft, unpaid, overdue

    public func includes(_ status: InvoiceStatus) -> Bool {
        switch self {
        case .all: true
        case .draft: status == .draft
        case .unpaid: status == .sent || status == .overdue
        case .overdue: status == .overdue
        }
    }
}
