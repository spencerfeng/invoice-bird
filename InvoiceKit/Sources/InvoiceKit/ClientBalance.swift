import Foundation

/// A client row's right side (board Clients): what they owe and a short invoice count.
public struct ClientBalance: Hashable, Sendable {
    /// One of the client's invoices: where it stands and its total.
    public typealias Entry = InvoiceAmount

    /// Sent and overdue totals, one per currency in code order. Drafts aren't owed yet; paid and void aren't owed.
    public let owed: [Money]

    /// How the amount is coloured: the Overdue colour, the text colour, or grey for nothing owed.
    public enum Tone: Hashable, Sendable {
        case overdue, owed, settled
    }

    public let tone: Tone

    /// The line under the amount. The app supplies the words, so they pluralise and translate.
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
        owed = InvoiceAmount.totals(entries) { [.sent, .overdue].contains($0) }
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
