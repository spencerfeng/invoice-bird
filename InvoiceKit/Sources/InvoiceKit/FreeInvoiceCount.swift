import Foundation

/// The free plan's monthly cap (DESIGN.md, Free and Premium): 2 new invoices a calendar month in the user's time
/// zone. An invoice counts when it's made, by its id, so deleting or voiding it never gives the slot back.
public struct FreeInvoiceCount: Equatable, Sendable, Codable {
    /// New invoices a calendar month on the free plan.
    public static let invoicesPerMonth = 2

    /// The month counted, as "2026-12", and the invoices made in it.
    public private(set) var month: String?
    public private(set) var ids: Set<UUID> = []

    public init() {}

    /// As kept in iCloud's key-value store and the Keychain.
    public var data: Data {
        (try? JSONEncoder().encode(self)) ?? Data()
    }

    /// A stored count; nil if the data isn't one.
    public init?(data: Data) {
        guard let count = try? JSONDecoder().decode(Self.self, from: data) else { return nil }
        self = count
    }

    /// Counts an invoice made at `madeAt`, once however often it's recorded. One from a month earlier than the
    /// count's (another device a time zone ahead has moved on) is left out, so it can't wipe the newer month.
    public mutating func record(_ id: UUID, madeAt: Date, calendar: Calendar) {
        let made = Self.month(of: madeAt, calendar: calendar)
        if let month, made < month {
            return
        }
        if made != month {
            month = made
            ids = []
        }
        ids.insert(id)
    }

    /// New invoices made in `today`'s month.
    public func used(today: Date, calendar: Calendar) -> Int {
        month == Self.month(of: today, calendar: calendar) ? ids.count : 0
    }

    /// Whether the free plan can make another invoice this month.
    public func allowsNew(today: Date, calendar: Calendar) -> Bool {
        used(today: today, calendar: calendar) < Self.invoicesPerMonth
    }

    /// This count and another device's (or the Keychain's) together: the same month's ids as a union, else the
    /// newer month's. Months as "yyyy-MM" sort as text.
    public func merged(with other: FreeInvoiceCount) -> FreeInvoiceCount {
        guard let theirs = other.month else { return self }
        guard let mine = month, mine >= theirs else { return other }
        guard mine == theirs else { return self }
        var both = self
        both.ids.formUnion(other.ids)
        return both
    }

    private static func month(of date: Date, calendar: Calendar) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
    }
}
