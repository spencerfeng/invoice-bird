import Foundation
import InvoiceKit

extension Money {
    /// "$1,800.00" in the iPhone's own style; another currency reads like "EUR 300.00" in Australia.
    func text(locale: Locale = .current) -> String {
        amount.formatted(.currency(code: currency.code).locale(locale))
    }
}
