import Foundation

/// How new invoices are numbered: a prefix and the next number as typed, leading zeros kept.
public struct InvoiceNumbering: Hashable, Sendable {
    public let prefix: String
    public let nextNumber: String

    /// The longest next number accepted, so the counter always fits in an `Int`.
    static let maxDigits = 18

    /// Nil unless `nextNumber` is 1 to 18 ASCII digits.
    public init?(prefix: String, nextNumber: String) {
        guard (1 ... Self.maxDigits).contains(nextNumber.count), nextNumber.allSatisfy(\.isASCIIDigit) else {
            return nil
        }
        self.prefix = prefix
        self.nextNumber = nextNumber
    }

    /// The stored next number, or one past the highest with this prefix if higher, so a hand-typed INV-0042 makes the
    /// next INV-0043.
    public func numberForNewInvoice(existing: [String]) -> String {
        let highest = existing.compactMap(counter).max() ?? 0
        return prefix + padded(max(storedCounter, highest + 1))
    }

    /// Whether `number` matches another invoice's, ignoring case and surrounding spaces. "INV-042" and "INV-0042"
    /// differ.
    public static func isDuplicate(_ number: String, among others: [String]) -> Bool {
        let key = comparisonKey(number)
        return others.contains { comparisonKey($0) == key }
    }

    private static func comparisonKey(_ number: String) -> String {
        number.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    /// The numbering after `number` was created: the next number moves past it, so it stays used even if deleted or
    /// voided.
    public func advanced(past number: String) -> InvoiceNumbering {
        guard let used = counter(number), used + 1 > storedCounter else { return self }
        return InvoiceNumbering(checkedPrefix: prefix, nextNumber: padded(used + 1))
    }

    private init(checkedPrefix prefix: String, nextNumber: String) {
        self.prefix = prefix
        self.nextNumber = nextNumber
    }

    private var storedCounter: Int {
        Int(nextNumber) ?? 1
    }

    /// The counter if `number` is this prefix plus 1 to 18 digits (42 for "INV-0042"). Matched as
    /// ``isDuplicate(_:among:)`` compares, so numbering never hands out a number it would flag.
    private func counter(_ number: String) -> Int? {
        let key = Self.comparisonKey(number)
        // Normalised like a number's start: leading spaces trimmed and lowercased, a trailing space kept (in "INV 0001"
        // it's part of the number). The "0" protects it.
        let prefixKey = Self.comparisonKey(prefix + "0").dropLast()
        guard key.hasPrefix(prefixKey) else { return nil }
        let digits = key.dropFirst(prefixKey.count)
        guard (1 ... Self.maxDigits).contains(digits.count), digits.allSatisfy(\.isASCIIDigit) else { return nil }
        return Int(digits)
    }

    /// The counter zero-padded to the width the user typed ("0001" keeps four digits).
    private func padded(_ counter: Int) -> String {
        let digits = String(counter)
        return String(repeating: "0", count: max(0, nextNumber.count - digits.count)) + digits
    }
}
