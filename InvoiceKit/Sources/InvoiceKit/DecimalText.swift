import Foundation

/// Reads a number the user typed, with the locale's decimal separator ("95.50", or "95,50" in Germany).
/// Stricter than `Decimal(string:)`, which accepts "10abc" as 10 and "1e2" as 100.
public enum DecimalText {
    /// The value and how many digits follow the decimal separator, or nil for anything that isn't a plain
    /// number. A leading minus is read, so callers can refuse it with their own message. Thousands separators
    /// are allowed only in their proper places ("1,800.00", or Indian "1,50,000"), so "1,8" is never read as 18.
    public static func parse(_ text: String, locale: Locale) -> (value: Decimal, decimals: Int)? {
        // Every locale's separators are one character today; anything else falls back to "." and none.
        let separator = locale.decimalSeparator.flatMap { $0.count == 1 ? Character($0) : nil } ?? "."
        let grouping = locale.groupingSeparator.flatMap { $0.count == 1 ? Character($0) : nil }
        var body = Substring(text.trimmingCharacters(in: .whitespaces))
        let negative = body.first == "-"
        if negative {
            body = body.dropFirst()
        }

        let pieces = body.split(separator: separator, maxSplits: 1, omittingEmptySubsequences: false)
        guard let whole = ungrouped(pieces[0], grouping: grouping == separator ? nil : grouping) else { return nil }
        let fraction = pieces.count > 1 ? pieces[1] : ""
        guard
            !(whole.isEmpty && fraction.isEmpty),
            (whole + fraction).allSatisfy(\.isASCIIDigit),
            let magnitude = Decimal(
                string: "\(whole.isEmpty ? "0" : whole).\(fraction.isEmpty ? "0" : fraction)",
                locale: Locale(identifier: "en_US_POSIX"),
            )
        else { return nil }
        return (negative ? -magnitude : magnitude, fraction.count)
    }

    /// The whole part without thousands separators, or nil when they're out of place. The last group has three
    /// digits; the ones before it have three ("1,234,567") or, in Indian grouping, two ("12,34,567"); the first
    /// has one to three.
    private static func ungrouped(_ whole: Substring, grouping: Character?) -> Substring? {
        guard let grouping, whole.contains(grouping) else { return whole }
        let groups = whole.split(separator: grouping, omittingEmptySubsequences: false)
        guard
            let first = groups.first, let last = groups.last, (1 ... 3).contains(first.count), last.count == 3,
            groups.dropFirst().dropLast().allSatisfy({ (2 ... 3).contains($0.count) })
        else { return nil }
        return Substring(groups.joined())
    }
}
