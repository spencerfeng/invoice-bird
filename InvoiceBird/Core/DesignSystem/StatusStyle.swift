import InvoiceKit
import SwiftUI

/// How each invoice status looks: the colour bar on its row (DESIGN.md: Draft grey, Sent blue, Overdue
/// orange-red, Paid green, Void light grey). The colours live in the asset catalog with dark-mode versions.
/// The bar is decoration: rows always say the status in words, so colour is never the only cue.
enum StatusStyle {
    static func colorResource(for status: InvoiceStatus) -> ColorResource {
        switch status {
        case .draft: .statusDraft
        case .sent: .statusSent
        case .overdue: .statusOverdue
        case .paid: .statusPaid
        case .void: .statusVoid
        }
    }

    /// The status in words, as rows and the detail show it.
    static func title(for status: InvoiceStatus) -> String {
        switch status {
        case .draft: String(localized: "Draft")
        case .sent: String(localized: "Sent")
        case .overdue: String(localized: "Overdue")
        case .paid: String(localized: "Paid")
        case .void: String(localized: "Void")
        }
    }

    static func color(for status: InvoiceStatus) -> Color {
        Color(colorResource(for: status))
    }
}
