import Observation
import SwiftData

/// First-launch setup: welcome, business, tax, then the last screen. Not skippable; each step saves on its main button,
/// so a relaunch resumes at the unfinished step.
@Observable
@MainActor
final class SetupFlow {
    /// The step on screen, or nil before ``start()`` has run.
    private(set) var step: SetupStep?

    private let context: ModelContext
    private let alwaysStartAtWelcome: Bool

    /// `alwaysStartAtWelcome` is the Debug-only setup switch: start at welcome with the saved business pre-filled.
    /// Restoring from iCloud comes before setup (``AppNavigation``).
    init(context: ModelContext, alwaysStartAtWelcome: Bool = false) {
        self.context = context
        self.alwaysStartAtWelcome = alwaysStartAtWelcome
    }

    /// Opens at the step setup was left on.
    func start() async {
        step = alwaysStartAtWelcome ? .welcome : (try? SetupProgress.resumeStep(in: context)) ?? .welcome
    }

    func getStarted() {
        step = .business
    }

    func businessSaved() {
        step = .tax
    }

    /// Back one step: Tax to Your business, Your business to Welcome.
    func back() {
        switch step {
        case .tax: step = .business
        case .business: step = .welcome
        default: break
        }
    }

    func taxFinished() {
        step = .done
    }
}
