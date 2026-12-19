import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Where the app is: first-launch setup, or the tabs and which one is selected. Owned at the root so setup can
/// hand over to Home ("Go to Home") and Home's tiles can open Invoices on a chip.
@Observable
@MainActor
final class AppNavigation {
    var selectedTab = AppTab.home
    private(set) var showsSetup: Bool
    /// The Debug-only switch for working on setup: setup opens at Welcome on every launch.
    let alwaysShowSetup: Bool

    /// Before setup on a new install: waiting to hear whether this is a Premium user whose business is in iCloud.
    enum Restore: Equatable {
        /// The App Store hasn't said yet whether this is Premium.
        case checkingPremium
        /// "Restoring from iCloud…": Premium syncs, and iCloud's data is on its way.
        case restoring
    }

    /// Nil once setup or the tabs are showing; only a new install, with nothing saved yet, starts here.
    private(set) var restore: Restore?
    /// While restoring, sync is in trouble (it retries by itself): Set up while waiting is offered at once.
    private(set) var offersSetUpNow = false
    /// A business whose setup finished before this was opened came from iCloud, not from this setup (by the
    /// iPhones' clocks).
    private let openedAt: Date
    /// "Your business arrived from iCloud": after Set up while waiting, iCloud's business replaced anything set up
    /// here.
    var showsBusinessArrived = false
    /// When Set up while waiting was chosen, kept across launches until iCloud's business arrives.
    private let defaults: UserDefaults
    static let setUpWhileWaitingKey = "SetUpWhileWaitingChosenAt"

    init(context: ModelContext, alwaysShowSetup: Bool = false, defaults: UserDefaults = .standard, now: Date = .now) {
        self.alwaysShowSetup = alwaysShowSetup
        self.defaults = defaults
        openedAt = now
        let step = try? SetupProgress.resumeStep(in: context)
        showsSetup = alwaysShowSetup || step != nil
        restore = !alwaysShowSetup && step == .welcome ? .checkingPremium : nil
    }

    /// What's known about Premium, sync and iCloud's data: decides between restoring, setup and the tabs. A
    /// business arriving from iCloud ends setup at any step, so setup never saves over it.
    func update(_ signals: RestoreSignals) {
        noticeReplacedBusiness(signals.businessFinishedAt)
        guard showsSetup, !alwaysShowSetup else { return }
        if let finished = signals.businessFinishedAt, finished < openedAt {
            restore = nil
            leaveSetup()
        } else if restore == nil {
            return
        } else if !signals.premiumKnown {
            restore = .checkingPremium
        } else if signals.isPremium, signals.syncs, !signals.caughtUp {
            restore = .restoring
            offersSetUpNow = signals.syncTrouble
        } else {
            restore = nil
        }
    }

    /// "Set up while waiting" on Restoring from iCloud…: setup starts. If iCloud's business arrives later it
    /// replaces the one set up here, and the user is told once.
    func setUpWhileWaiting(now: Date = .now) {
        restore = nil
        defaults.set(now, forKey: Self.setUpWhileWaitingKey)
    }

    /// A business that finished setup before Set up while waiting was chosen came from iCloud. This goes by the
    /// iPhones' clocks, which iOS keeps to within a second or so.
    private func noticeReplacedBusiness(_ finishedAt: Date?) {
        guard
            let chosen = defaults.object(forKey: Self.setUpWhileWaitingKey) as? Date,
            let finishedAt, finishedAt < chosen
        else { return }
        defaults.removeObject(forKey: Self.setUpWhileWaitingKey)
        showsBusinessArrived = true
    }

    /// Set by "Create my first invoice"; Home opens a new invoice once, then clears it.
    private(set) var wantsNewInvoice = false

    /// Ends setup's screens and opens Home, with a new invoice on top if `creatingInvoice`.
    func leaveSetup(creatingInvoice: Bool = false) {
        selectedTab = .home
        wantsNewInvoice = creatingInvoice
        showsSetup = false
    }

    /// Whether a new invoice was asked for; true only once per request.
    func takeNewInvoiceRequest() -> Bool {
        defer { wantsNewInvoice = false }
        return wantsNewInvoice
    }

    /// The chip a Home tile asked Invoices to show; Invoices takes it once.
    private(set) var requestedInvoiceFilter: InvoiceFilter?

    /// A Home tile: Outstanding opens Unpaid, Overdue opens Overdue, Drafts opens Draft.
    func showInvoices(_ filter: InvoiceFilter) {
        requestedInvoiceFilter = filter
        selectedTab = .invoices
    }

    /// The chip asked for, if any; given once per request.
    func takeInvoiceFilterRequest() -> InvoiceFilter? {
        defer { requestedInvoiceFilter = nil }
        return requestedInvoiceFilter
    }
}

/// What restoring from iCloud waits on.
struct RestoreSignals: Hashable {
    let premiumKnown: Bool
    let isPremium: Bool
    /// The store syncs, or will once it's reopened.
    let syncs: Bool
    /// The syncing store's first download has finished.
    let caughtUp: Bool
    /// Setting up or downloading failed, or the store with sync wouldn't open; sync may still recover.
    let syncTrouble: Bool
    /// When the earliest finished business in the store finished setup, if there is one.
    let businessFinishedAt: Date?
}
