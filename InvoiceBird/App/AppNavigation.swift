import Observation
import SwiftData

/// Where the app is: first-launch setup, or the tabs and which one is selected. Owned at the root so setup can
/// hand over to a tab ("Go to Invoices").
@Observable
@MainActor
final class AppNavigation {
    var selectedTab = AppTab.invoices
    private(set) var showsSetup: Bool

    /// `alwaysShowSetup` is the Debug-only switch for working on setup: setup opens on every launch.
    init(context: ModelContext, alwaysShowSetup: Bool = false) {
        showsSetup = alwaysShowSetup || (try? SetupProgress.resumeStep(in: context)) != nil
    }

    /// Ends setup's screens and opens `tab`.
    func leaveSetup(to tab: AppTab) {
        selectedTab = tab
        showsSetup = false
    }
}
