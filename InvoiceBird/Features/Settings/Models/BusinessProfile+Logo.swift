import SwiftData

extension BusinessProfile {
    var hasLogo: Bool {
        logoOriginalData != nil || logoProcessedData != nil
    }

    /// Remove (asked first): the logo goes from every PDF; the switches stay as they were.
    func removeLogo(in context: ModelContext) throws {
        logoOriginalData = nil
        logoCrop = nil
        logoProcessedData = nil
        try context.saveOrRollback()
    }
}
