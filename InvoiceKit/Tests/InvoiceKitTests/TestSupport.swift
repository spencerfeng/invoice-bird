import Foundation
@testable import InvoiceKit
import Testing

/// Exact decimals from text. `Decimal` float literals go through `Double` and can pick up binary noise.
/// Bad text fails the current test instead of stopping the whole run.
func dec(_ text: String, sourceLocation: SourceLocation = #_sourceLocation) -> Decimal {
    guard let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) else {
        Issue.record("Not a decimal: \(text)", sourceLocation: sourceLocation)
        return 0
    }
    return value
}

func money(_ text: String, _ currency: Currency, sourceLocation: SourceLocation = #_sourceLocation) -> Money {
    Money(dec(text, sourceLocation: sourceLocation), currency: currency)
}

func aud(_ text: String) -> Money {
    money(text, .aud)
}

func gbp(_ text: String) -> Money {
    money(text, .gbp)
}

func cad(_ text: String) -> Money {
    money(text, .cad)
}

func jpy(_ text: String) -> Money {
    money(text, .jpy)
}

extension Currency {
    /// A currency the tests rely on; missing means the currency table itself is broken.
    private static func known(_ code: String) -> Currency {
        guard let currency = Currency(code: code) else { preconditionFailure("\(code) is not a known currency") }
        return currency
    }

    static let aud = known("AUD")
    static let gbp = known("GBP")
    static let cad = known("CAD")
    static let jpy = known("JPY")
}

let gst10 = TaxRateParts(name: "GST", percent: dec("10"))
let gstFree = TaxRateParts(name: "GST free", percent: dec("0"))
let vat20 = TaxRateParts(name: "VAT", percent: dec("20"))
let quebec = TaxRateParts(components: [
    TaxComponent(name: "GST", percent: dec("5")),
    TaxComponent(name: "QST", percent: dec("9.975")),
])
