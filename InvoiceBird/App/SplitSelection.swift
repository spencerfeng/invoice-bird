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

    /// Selected, but no longer among `models`: deleted, such as on another device.
    func isGone(from models: [Model]) -> Bool {
        id != nil && model(in: models) == nil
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

    /// The same, with `top` (such as the client's invoice) to push on the selected model when it's open there and
    /// among `tops`; never on Archived. It goes on once the model's screen has appeared: pushed with it, as the stack
    /// replaced the split, the top screen's ⋯ was sometimes left stuck as a blank button.
    func fold<Top: PersistentModel>(
        in models: [Model],
        otherwise route: some Hashable?,
        then top: SplitSelection<Top>,
        in tops: [Top],
    ) -> Fold<Top> {
        let next = model(in: models) == nil ? nil : top.model(in: tops)
        return Fold(path: stackPath(in: models, otherwise: route), next: next)
    }
}

/// Folding the Duo: the phone's stack, and what to push on it once its top screen has appeared.
struct Fold<Next> {
    let path: NavigationPath
    let next: Next?
}

extension Array where Element: PersistentModel {
    /// Whether `model` is still among these (a screen's query), by id alone: a screen pushed with a model shows it
    /// only while this holds, so a model deleted elsewhere, such as on another device, is never read.
    func lists(_ model: Element) -> Bool {
        let id = model.persistentModelID
        return contains { $0.persistentModelID == id }
    }
}
