import Foundation

public extension TaxRateParts {
    /// The printed name, joined with " + " for two parts; also the PDF's tax column.
    var displayName: String {
        components.map(\.name).joined(separator: " + ")
    }

    /// All parts together, e.g. 12 for GST 5% + PST 7%.
    var combinedPercent: Decimal {
        components.reduce(Decimal(0)) { $0 + $1.percent }
    }

    /// The name and total %.
    var summary: String {
        "\(displayName) \(Self.percentText(combinedPercent))"
    }

    /// How a line names its rate (item caption and sheet): name and %, or just the name at 0%, which already says it.
    var lineLabel: String {
        combinedPercent == 0 ? displayName : summary
    }

    /// The % with the decimals typed, no trailing zeros. Always ".": the app is English only.
    static func percentText(_ percent: Decimal) -> String {
        var value = percent
        var normalized = Decimal()
        NSDecimalRound(&normalized, &value, 3, .plain)
        return "\(normalized.formatted(.number.locale(Locale(identifier: "en_US_POSIX")).grouping(.never)))%"
    }
}
