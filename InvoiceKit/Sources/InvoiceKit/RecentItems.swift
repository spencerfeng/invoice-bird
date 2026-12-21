import Foundation

/// The Add Item sheet's chips (board ItemEdit): recent lines to fill in again, with no saved-items catalog.
public enum RecentItems {
    /// The most recently used line for each description (ignoring case and surrounding spaces), newest first,
    /// at most `limit`. Lines with a blank description are skipped; ties keep the order given.
    public static func pick<Line>(
        _ lines: [Line],
        limit: Int,
        description: (Line) -> String,
        usedAt: (Line) -> Date,
    ) -> [Line] {
        var seen = Set<String>()
        var picked: [Line] = []
        // Newest first; lines used at the same moment (one invoice's) keep the order they came in.
        let newestFirst = lines.enumerated().sorted { lhs, rhs in
            let (left, right) = (usedAt(lhs.element), usedAt(rhs.element))
            return left == right ? lhs.offset < rhs.offset : left > right
        }
        for line in newestFirst.map(\.element) {
            let key = description(line).trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !key.isEmpty, seen.insert(key).inserted else { continue }
            picked.append(line)
            if picked.count == limit {
                break
            }
        }
        return picked
    }
}
