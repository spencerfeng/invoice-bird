import SwiftData

extension ModelContext {
    /// Saves, or on failure undoes the unsaved changes and throws, so a screen never shows a change that
    /// wasn't kept.
    func saveOrRollback() throws {
        do {
            try save()
        } catch {
            rollback()
            throw error
        }
    }
}
