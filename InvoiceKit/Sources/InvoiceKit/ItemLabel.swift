import Foundation

/// How an item is shown: its name with the description under it, or just the description on an item without a name (one
/// made before items had names, or left blank).
public struct ItemLabel: Hashable, Sendable {
    public let title: String
    /// The description under a name; nil when there's none, or it's already the title.
    public let detail: String?
    public let hasName: Bool

    public init(name: String, description: String) {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        hasName = !name.isEmpty
        title = hasName ? name : description
        detail = hasName && !description.isBlank ? description : nil
    }

    /// The title ignoring case and surrounding spaces: two items with the same key are the same one. Empty with neither
    /// a name nor a description.
    public var key: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

extension String {
    var isBlank: Bool {
        trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
}
