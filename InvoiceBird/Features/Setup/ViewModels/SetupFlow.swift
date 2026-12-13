import Observation
import SwiftData

/// What the Premium check says before setup starts (phase 12, case b).
enum SetupStart: Sendable {
    case showSetup
    /// Premium on a new or reset phone with iCloud data: show "Restoring from iCloud…" and skip setup once the
    /// business profile arrives.
    case restoreFromICloud
}

/// First-launch setup: Welcome, Your business, Tax, then "You're all set". Not skippable; each step saves on its
/// main button, so after a relaunch it resumes at the unfinished step.
@Observable
@MainActor
final class SetupFlow {
    /// The step on screen, or nil before ``start()`` has run.
    private(set) var step: SetupStep?
    private(set) var isRestoring = false

    private let context: ModelContext
    private let restoreCheck: () async -> SetupStart
    private let alwaysStartAtWelcome: Bool

    /// `restoreCheck` is the Premium check. Until phase 12 it always says ``SetupStart/showSetup``.
    /// `alwaysStartAtWelcome` is the Debug-only switch for working on setup: it starts at Welcome every time,
    /// with the saved business pre-filled.
    init(
        context: ModelContext,
        alwaysStartAtWelcome: Bool = false,
        restoreCheck: @escaping () async -> SetupStart = { .showSetup },
    ) {
        self.context = context
        self.alwaysStartAtWelcome = alwaysStartAtWelcome
        self.restoreCheck = restoreCheck
    }

    /// Asks the Premium check, then opens at the step setup was left on.
    func start() async {
        if await restoreCheck() == .restoreFromICloud {
            isRestoring = true
            return
        }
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
