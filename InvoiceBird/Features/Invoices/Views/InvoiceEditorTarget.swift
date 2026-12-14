import SwiftData

/// What the invoice editor is open for.
enum InvoiceEditorTarget: Identifiable {
    case new
    case edit(Invoice)

    var id: AnyHashable {
        switch self {
        case .new: AnyHashable("new")
        case let .edit(invoice): AnyHashable(invoice.persistentModelID)
        }
    }
}
