import SwiftData
import SwiftUI

/// The invoice or client open beside its list on the Duo's inner screen. Kept by id, so it survives folding and a
/// deleted one is simply not found; a voided invoice stays selected and shows as void.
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

    /// The same, also pushing `top` (such as the client's invoice) once the model's screen has appeared, never on
    /// Archived. Pushed together as the stack replaced the split, its ⋯ was sometimes left blank.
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
    /// Whether `model` is still in this query, by id: a pushed screen shows its model only while this holds, so a model
    /// deleted elsewhere is never read.
    func lists(_ model: Element) -> Bool {
        let id = model.persistentModelID
        return contains { $0.persistentModelID == id }
    }
}
