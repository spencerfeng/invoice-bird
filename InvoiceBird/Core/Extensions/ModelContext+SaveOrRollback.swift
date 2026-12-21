import SwiftData

extension ModelContext {
    /// Saves, or rolls back and throws, so a screen never shows a change that wasn't kept.
    func saveOrRollback() throws {
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }
}
