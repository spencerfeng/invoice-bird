import Foundation
import InvoiceKit

extension BusinessProfile {
    /// "GST 10%", or "Choose a rate" once the default has been archived or deleted.
    var defaultRateTitle: String {
        defaultTaxRate.map(\.parts.summary) ?? String(localized: "Choose a rate")
    }
}
