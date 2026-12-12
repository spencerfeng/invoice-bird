import Foundation

/// An ISO 4217 currency that money can be held in, with its minor units (2 for AUD, 0 for JPY, 3 for BHD).
///
/// Only real currencies are accepted: unknown codes and the non-money codes (gold, test, "no currency")
/// return nil, so a typo can't silently get two decimal places.
public struct Currency: Hashable, Sendable {
    /// Uppercase ISO code, e.g. "AUD".
    public let code: String
    public let minorUnits: Int

    /// Trims and uppercases `code`, then returns nil if it isn't a known currency.
    public init?(code: String) {
        let normalized = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard let minorUnits = Self.minorUnitsByCode[normalized] else { return nil }
        self.code = normalized
        self.minorUnits = minorUnits
    }

    /// Precious metals, IMF units, testing and "no currency" codes: ISO lists them, but nobody invoices in them.
    private static let nonMoneyCodes: Set = [
        "XAG", "XAU", "XBA", "XBB", "XBC", "XBD", "XDR", "XPD", "XPT", "XSU", "XTS", "XUA", "XXX",
    ]

    /// Built once: a currency formatter per code is too slow to make on every rounding.
    private static let minorUnitsByCode: [String: Int] = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .currency
        var table: [String: Int] = [:]
        for currency in Locale.Currency.isoCurrencies where !nonMoneyCodes.contains(currency.identifier) {
            formatter.currencyCode = currency.identifier
            table[currency.identifier] = formatter.maximumFractionDigits
        }
        return table
    }()
}

extension Currency: Codable {
    /// Encoded as its code, e.g. "AUD".
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(code)
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let code = try container.decode(String.self)
        guard let currency = Currency(code: code) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Unknown currency code \(code)")
        }
        self = currency
    }
}
