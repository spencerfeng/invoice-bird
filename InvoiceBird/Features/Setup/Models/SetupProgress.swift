import SwiftData

/// Where setup stands, read from what's saved. Each step saves on its main button, so setup reopens at the unfinished
/// step.
enum SetupProgress {
    /// The step to open at, or nil when setup is finished and the app should show its tabs.
    @MainActor
    static func resumeStep(in context: ModelContext) throws -> SetupStep? {
        guard let profile = try BusinessProfile.current(in: context) else { return .welcome }
        return profile.setupFinishedAt == nil ? .tax : nil
    }
}
