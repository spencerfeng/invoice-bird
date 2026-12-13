import SwiftData

/// The result of opening the store at launch. A failure is shown on a screen rather than crashing, so the
/// person can see what's wrong; their data stays on the iPhone untouched.
enum StoreLaunch {
    case ready(ModelContainer)
    /// What went wrong, for the error screen and a bug report.
    case failed(String)

    init(open: () throws -> ModelContainer) {
        do {
            self = try .ready(open())
        } catch {
            self = .failed(String(describing: error))
        }
    }
}
