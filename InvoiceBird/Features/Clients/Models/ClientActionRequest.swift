import Foundation

/// A Delete or Archive waiting for the user to confirm it. The words are taken when the dialog opens, so they
/// don't change while it closes (once archived, the client's own action reads "unarchive").
struct ClientActionRequest: Identifiable {
    let id = UUID()
    let action: Client.ListAction
    let title: String
    let message: String
    private let perform: (Client.ListAction) throws -> Void

    /// `perform` does the action once confirmed: the client's own `perform`, or the edit sheet's model.
    @MainActor
    init(client: Client, perform: @escaping (Client.ListAction) throws -> Void) {
        action = client.listAction
        title = action.title
        message = action.confirmation(clientName: client.name)
        self.perform = perform
    }

    func confirm() throws {
        try perform(action)
    }
}

extension Client.ListAction {
    /// "Delete Client", "Archive Client" or "Unarchive Client": the edit sheet's button and the dialog's title.
    var title: String {
        switch self {
        case .delete: String(localized: "Delete Client")
        case .archive: String(localized: "Archive Client")
        case .unarchive: String(localized: "Unarchive Client")
        }
    }

    /// The row's swipe action: "Delete", "Archive" or "Unarchive".
    var shortTitle: String {
        switch self {
        case .delete: String(localized: "Delete")
        case .archive: String(localized: "Archive")
        case .unarchive: String(localized: "Unarchive")
        }
    }

    var systemImage: String {
        switch self {
        case .delete: "trash"
        case .archive: "archivebox"
        case .unarchive: "tray.and.arrow.up"
        }
    }

    /// Delete and Archive are red and confirmed first; Unarchive is neither.
    var needsConfirmation: Bool {
        self != .unarchive
    }

    /// The dialog's message; Unarchive has none.
    func confirmation(clientName: String) -> String {
        switch self {
        case .delete:
            return String(localized: "Delete \(clientName)? This can't be undone.")
        case let .archive(invoiceCount):
            let leaves = String(localized: "\(clientName) leaves your client list and the New Invoice picker.")
            let stay = String(localized: "Their \(invoiceCount) invoices stay.")
            return "\(leaves) \(stay)"
        case .unarchive:
            return ""
        }
    }
}
