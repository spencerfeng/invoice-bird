import Observation
import SwiftData

/// Where the app is: first-launch setup, or the tabs and which one is selected. Owned at the root so setup can
/// hand over to a tab ("Go to Invoices").
@Observable
@MainActor
final class AppNavigation {
    var selectedTab = AppTab.invoices
    private(set) var showsSetup: Bool
    /// The Debug-only switch for working on setup: setup opens at Welcome on every launch.
    let alwaysShowSetup: Bool

    init(context: ModelContext, alwaysShowSetup: Bool = false) {
        self.alwaysShowSetup = alwaysShowSetup
        showsSetup = alwaysShowSetup || (try? SetupProgress.resumeStep(in: context)) != nil
    }

    /// Set by "Create my first invoice"; the Invoices tab opens a new invoice once, then clears it.
    private(set) var wantsNewInvoice = false

    /// Ends setup's screens and opens `tab`, with a new invoice on top if `creatingInvoice`.
    func leaveSetup(to tab: AppTab, creatingInvoice: Bool = false) {
        selectedTab = tab
        wantsNewInvoice = creatingInvoice
        showsSetup = false
    }

    /// Whether a new invoice was asked for; true only once per request.
    func takeNewInvoiceRequest() -> Bool {
        defer { wantsNewInvoice = false }
        return wantsNewInvoice
    }
}
