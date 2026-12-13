import Foundation

/// What a client row shows on the right (board Clients): how much the client owes and a short count of their
/// invoices.
public struct ClientBalance: Hashable, Sendable {
    /// One of the client's invoices: where it stands and its total.
    public struct Entry: Hashable, Sendable {
        public let status: InvoiceStatus
        public let total: Money

        public init(status: InvoiceStatus, total: Money) {
            self.status = status
            self.total = total
        }
    }

    /// The total of sent and overdue invoices, one amount per currency, in currency code order. Drafts aren't
    /// owed yet; paid and void invoices aren't owed at all.
    public let owed: [Money]

    /// How the amount is coloured: the Overdue colour, the text colour, or grey for nothing owed.
    public enum Tone: Hashable, Sendable {
        case overdue, owed, settled
    }

    public let tone: Tone

    /// The line under the amount ("1 overdue", "1 draft", "3 invoices", "No invoices"). The app writes the
    /// words, so they can be pluralised and translated.
    public enum Count: Hashable, Sendable {
        case overdue(Int)
        /// Every invoice that counts is a draft.
        case drafts(Int)
        /// Every invoice except void ones.
        case invoices(Int)
        case none
    }

    public let count: Count

    public init(_ entries: [Entry]) {
        let unpaid = entries.filter { [.sent, .overdue].contains($0.status) }.map(\.total)
        owed = Dictionary(grouping: unpaid, by: \.currency)
            .map { currency, amounts in amounts.sum(in: currency) }
            .sorted { $0.currency.code < $1.currency.code }
        tone = if entries.contains(where: { $0.status == .overdue }) {
            .overdue
        } else if owed.isEmpty {
            .settled
        } else {
            .owed
        }
        let counted = entries.filter { $0.status != .void }
        let overdueCount = counted.count { $0.status == .overdue }
        count = if overdueCount > 0 {
            .overdue(overdueCount)
        } else if counted.isEmpty {
            .none
        } else if counted.allSatisfy({ $0.status == .draft }) {
            .drafts(counted.count)
        } else {
            .invoices(counted.count)
        }
    }
}
