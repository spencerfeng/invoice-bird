import SwiftData
import SwiftUI

/// The invoice or client open beside its list on the iPhone Duo's inner screen (the regular width size class). Kept
/// by id rather than as the model, so it carries across folding and unfolding, and so a selection that has been
/// deleted is simply not found: nothing reads a deleted model. A voided invoice is still there, so it stays
/// selected and shows as void.
struct SplitSelection<Model: PersistentModel>: Equatable {
    private(set) var id: PersistentIdentifier?

    mutating func select(_ model: Model) {
        id = model.persistentModelID
    }

    mutating func clear() {
        id = nil
    }

    func isSelected(_ model: Model) -> Bool {
        id == model.persistentModelID
    }

    /// The selected model, if it's among `models` (a screen's query); nil when nothing is selected or it's gone.
    func model(in models: [Model]) -> Model? {
        guard let id else { return nil }
        return models.first { $0.persistentModelID == id }
    }

    /// Folding the Duo: the phone's stack, with the selected model pushed on the list, or just the list.
    func stackPath(in models: [Model]) -> NavigationPath {
        stackPath(in: models, otherwise: Never?.none)
    }

    /// The same, or `route` (such as Archived) when nothing is selected, so what was beside the list stays open.
    func stackPath(in models: [Model], otherwise route: some Hashable?) -> NavigationPath {
        var path = NavigationPath()
        if let model = model(in: models) {
            path.append(model)
        } else if let route {
            path.append(route)
        }
        return path
    }

    /// The same, with `top` (such as the client's invoice) pushed on the selected model when it's open there and
    /// among `tops`; never on Archived.
    func stackPath<Top: PersistentModel>(
        in models: [Model],
        otherwise route: some Hashable?,
        then top: SplitSelection<Top>,
        in tops: [Top],
    ) -> NavigationPath {
        var path = stackPath(in: models, otherwise: route)
        if model(in: models) != nil, let opened = top.model(in: tops) {
            path.append(opened)
        }
        return path
    }
}
