import SwiftData

/// What the client sheet is open for.
enum ClientEditTarget: Identifiable {
    case new
    case edit(Client)

    var id: AnyHashable {
        switch self {
        case .new: AnyHashable("new")
        case let .edit(client): AnyHashable(client.persistentModelID)
        }
    }

    var client: Client? {
        if case let .edit(client) = self {
            client
        } else {
            nil
        }
    }
}
