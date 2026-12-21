import Foundation
import SwiftData

extension Client {
    /// Unarchived clients by name, ignoring case, for both the list and the client picker, so an archived client leaves
    /// both.
    static var active: FetchDescriptor<Client> {
        FetchDescriptor(
            predicate: #Predicate { !$0.isArchived },
            sortBy: [SortDescriptor(\.name, comparator: .localizedStandard)],
        )
    }

    /// Archived clients, by name: the Archived list at the bottom of Clients, where they can be unarchived.
    static var archived: FetchDescriptor<Client> {
        FetchDescriptor(
            predicate: #Predicate { $0.isArchived },
            sortBy: [SortDescriptor(\.name, comparator: .localizedStandard)],
        )
    }
}
