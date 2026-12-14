import SwiftData

/// What the invoice editor is open for.
enum InvoiceEditorTarget: Identifiable {
    case new
    /// New invoice for this client (from the client's screen).
    case newFor(Client)
    case edit(Invoice)
    /// Duplicate: a new invoice filled from this one.
    case duplicate(Invoice)

    var id: AnyHashable {
        switch self {
        case .new: AnyHashable("new")
        case let .newFor(client): AnyHashable(["new", "\(client.persistentModelID)"])
        case let .edit(invoice): AnyHashable(invoice.persistentModelID)
        case let .duplicate(invoice): AnyHashable(["duplicate", "\(invoice.persistentModelID)"])
        }
    }
}
