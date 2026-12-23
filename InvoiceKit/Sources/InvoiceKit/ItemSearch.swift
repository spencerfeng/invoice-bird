import Foundation

/// Finding saved items by what's typed, in the name and the description, ignoring case and accents.
public enum ItemSearch {
    /// The items that match, in the order given; all of them while nothing is typed.
    public static func filter<Item>(_ items: [Item], query: String, label: (Item) -> ItemLabel) -> [Item] {
        let query = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return items }
        return items.filter { Match(label($0), query: query) != nil }
    }

    /// The best matches for a name being typed, at most `limit`: titles that start with it, then titles with a word
    /// that does, then the rest. Equal matches keep the order given. None while nothing is typed.
    public static func suggestions<Item>(
        _ items: [Item],
        typed: String,
        limit: Int,
        label: (Item) -> ItemLabel,
    ) -> [Item] {
        let query = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return [] }
        let matches = items.enumerated().compactMap { offset, item in
            Match(label(item), query: query).map { (item: item, match: $0, offset: offset) }
        }
        return matches
            .sorted { ($0.match.rawValue, $0.offset) < ($1.match.rawValue, $1.offset) }
            .prefix(limit)
            .map(\.item)
    }

    /// How well an item matches, best first.
    private enum Match: Int {
        case titleStart, wordStart, title, detail

        init?(_ label: ItemLabel, query: String) {
            let title = label.title.trimmingCharacters(in: .whitespacesAndNewlines)
            if Self.starts(title, with: query) {
                self = .titleStart
            } else if
                title.split(whereSeparator: { !$0.isLetter && !$0.isNumber }).contains(where: {
                    Self.starts(title[$0.startIndex...], with: query)
                })
            {
                self = .wordStart
            } else if title.localizedStandardContains(query) {
                self = .title
            } else if label.detail?.localizedStandardContains(query) == true {
                self = .detail
            } else {
                return nil
            }
        }

        private static func starts(_ text: some StringProtocol, with query: String) -> Bool {
            text.range(of: query, options: [.anchored, .caseInsensitive, .diacriticInsensitive]) != nil
        }
    }
}
