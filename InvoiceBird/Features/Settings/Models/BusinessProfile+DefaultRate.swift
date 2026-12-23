import Foundation
import InvoiceKit

extension BusinessProfile {
    /// The default rate's name, or a prompt once it's been archived or deleted.
    var defaultRateTitle: String {
        defaultTaxRate.map(\.parts.summary) ?? String(localized: "Choose a rate")
    }

    /// The rate a new item starts with: the default, unless it was archived.
    var liveDefaultRate: TaxRate? {
        defaultTaxRate.flatMap { $0.isArchived ? nil : $0 }
    }
}
