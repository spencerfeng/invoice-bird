import Foundation

public extension TaxRateParts {
    /// The rate's name as printed: "GST", or "GST + PST" for a two-part rate. Also the PDF's tax column.
    var displayName: String {
        components.map(\.name).joined(separator: " + ")
    }

    /// All parts together, e.g. 12 for GST 5% + PST 7%.
    var combinedPercent: Decimal {
        components.reduce(Decimal(0)) { $0 + $1.percent }
    }

    /// "GST 10%", or "GST + PST 12%".
    var summary: String {
        "\(displayName) \(Self.percentText(combinedPercent))"
    }

    /// How a line names its rate (the item caption and the item sheet): "GST 10%", or just "GST free" for a 0%
    /// rate, whose name already says it.
    var lineLabel: String {
        combinedPercent == 0 ? displayName : summary
    }

    /// "12%", "9.975%": the decimals the user typed, without trailing zeros. Fixed to "." since the app is
    /// English only.
    static func percentText(_ percent: Decimal) -> String {
        var value = percent
        var normalized = Decimal()
        NSDecimalRound(&normalized, &value, 3, .plain)
        return "\(normalized.formatted(.number.locale(Locale(identifier: "en_US_POSIX")).grouping(.never)))%"
    }
}
