import SwiftData

extension Client {
    /// How a client leaves or returns to the list: the row's swipe action and the edit sheet's red button, each
    /// confirmed (DESIGN.md, Clients).
    enum ListAction: Equatable {
        /// No invoices: the client can be deleted.
        case delete
        /// Has invoices: the client leaves the list and the client picker, their invoices stay. The confirmation names
        /// the count.
        case archive(invoiceCount: Int)
        /// Archived: back to the list and the picker.
        case unarchive
    }

    var listAction: ListAction {
        if isArchived {
            return .unarchive
        }
        let invoiceCount = invoices?.count ?? 0
        return invoiceCount == 0 ? .delete : .archive(invoiceCount: invoiceCount)
    }

    /// Does `action` and saves. A delete is refused while the client has invoices, so none is ever orphaned.
    func perform(_ action: ListAction, in context: ModelContext) throws {
        switch action {
        case .delete:
            guard invoices?.isEmpty ?? true else { return }
            context.delete(self)
        case .archive:
            isArchived = true
        case .unarchive:
            isArchived = false
        }
        try context.save()
    }
}
