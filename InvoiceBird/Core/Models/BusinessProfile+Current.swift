import SwiftData

@MainActor
extension BusinessProfile {
    /// The user's business, or nil before setup has saved one (there is only ever one).
    static func current(in context: ModelContext) throws -> BusinessProfile? {
        try context.fetch(FetchDescriptor<BusinessProfile>()).first
    }
}
