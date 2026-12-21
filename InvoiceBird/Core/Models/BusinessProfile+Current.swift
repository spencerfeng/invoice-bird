import SwiftData

@MainActor
extension BusinessProfile {
    /// The business, or nil before setup saves one. There's one, except briefly after two iPhones merge: then the one
    /// that will be kept (``SyncDuplicates``).
    static func current(in context: ModelContext) throws -> BusinessProfile? {
        try context.fetch(FetchDescriptor<BusinessProfile>()).current
    }

    /// Which business is kept when two meet: a finished setup over an unfinished one, then the earliest. Every iPhone
    /// decides the same way.
    func isKept(over other: BusinessProfile) -> Bool {
        let finished = setupFinishedAt != nil
        if finished != (other.setupFinishedAt != nil) {
            return finished
        }
        return createdAt < other.createdAt
    }
}

@MainActor
extension [BusinessProfile] {
    /// The business that's kept (``BusinessProfile/isKept(over:)``), for screens reading a query.
    var current: BusinessProfile? {
        self.min { $0.isKept(over: $1) }
    }
}
