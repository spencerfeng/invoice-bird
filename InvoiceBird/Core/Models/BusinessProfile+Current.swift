import SwiftData

@MainActor
extension BusinessProfile {
    /// The user's business, or nil before setup has saved one. There's only ever one, except for a moment after
    /// two iPhones' data merges: then it's the one that will be kept (``SyncDuplicates``).
    static func current(in context: ModelContext) throws -> BusinessProfile? {
        try context.fetch(FetchDescriptor<BusinessProfile>()).min { $0.isKept(over: $1) }
    }

    /// Which of two businesses is kept when they meet: setup finished before one still part-way through, then the
    /// earliest made. Every iPhone decides the same way.
    func isKept(over other: BusinessProfile) -> Bool {
        let finished = setupFinishedAt != nil
        if finished != (other.setupFinishedAt != nil) {
            return finished
        }
        return createdAt < other.createdAt
    }
}
