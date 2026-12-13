import Foundation
import SwiftData

extension Client {
    /// Clients that aren't archived, by name (ignoring case): the Clients list and the New invoice picker both
    /// use this, so an archived client leaves both.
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
