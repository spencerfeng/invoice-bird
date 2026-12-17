import CoreData
import Foundation
import Observation

/// iCloud sync wired to Premium (DESIGN.md, iCloud sync): the store syncs with Premium, the iCloud sync switch
/// on and a signed-in iCloud account; otherwise everything stays on this iPhone.
@Observable
@MainActor
final class ICloudSync {
    static let switchKey = "ICloudSyncOn"
    static let lastSyncedKey = "ICloudLastSynced"

    /// The iCloud sync switch in Settings and You're Premium. On unless turned off, and remembered.
    var isOn: Bool {
        didSet { defaults.set(isOn, forKey: Self.switchKey) }
    }

    /// Until iCloud has been asked, taken as signed in, so a Premium launch opens the store syncing straight
    /// away rather than reopening it a moment later.
    private(set) var accountStatus = ICloudAccountStatus.available
    /// When sync last finished an upload or download, remembered for the next launch.
    private(set) var lastSynced: Date? {
        didSet { defaults.set(lastSynced, forKey: Self.lastSyncedKey) }
    }

    /// Sync's events that have started and not yet ended.
    private var running: Set<UUID> = []
    /// How the last finished event went: nil after a success.
    private var lastProblem: SyncStatus?
    /// Whether the open store syncs: not while You're Premium holds it, or if it wouldn't open with sync.
    private var storeSyncs = true
    /// The open store has brought down what's in iCloud: a download finished. A new phone restoring from iCloud
    /// waits for this.
    private(set) var hasCaughtUp = false
    /// Setting up or downloading failed and nothing has come down yet. Sync retries by itself; meanwhile a new
    /// phone restoring from iCloud offers to set up while waiting.
    private(set) var hasSyncTrouble = false
    /// Downloads finished while the app runs: each may bring another iPhone's duplicates to tidy.
    private(set) var downloads = 0

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let account: any ICloudAccount
    @ObservationIgnored private let isPremium: @MainActor () -> Bool

    init(defaults: UserDefaults, account: any ICloudAccount, isPremium: @escaping @MainActor () -> Bool) {
        self.defaults = defaults
        self.account = account
        self.isPremium = isPremium
        isOn = defaults.object(forKey: Self.switchKey) as? Bool ?? true
        lastSynced = defaults.object(forKey: Self.lastSyncedKey) as? Date
    }

    /// What Settings and You're Premium say: why it isn't syncing, or how it's going.
    var status: SyncStatus {
        guard isOn else { return .off }
        switch accountStatus {
        case .available: break
        case .noAccount: return .notSignedIn
        case .restricted, .unavailable: return .unavailable
        }
        guard storeSyncs else { return .waiting }
        if !running.isEmpty {
            return lastSynced == nil ? .uploading : .syncing
        }
        if let lastProblem {
            return lastProblem
        }
        return lastSynced.map(SyncStatus.synced) ?? .waiting
    }

    /// The store was opened, syncing or not: events an old one started will never end, so they no longer count
    /// as running.
    func storeReopened(syncing: Bool) {
        storeSyncs = syncing
        running = []
        hasCaughtUp = false
        hasSyncTrouble = false
    }

    /// One of sync's own events, as it starts or ends.
    func record(_ event: SyncEvent) {
        guard let end = event.endDate else {
            running.insert(event.id)
            return
        }
        running.remove(event.id)
        if event.kind == .import, event.succeeded {
            hasCaughtUp = true
            hasSyncTrouble = false
        } else if event.kind != .export, !event.succeeded, !hasCaughtUp {
            hasSyncTrouble = true
        }
        if event.kind == .import, event.succeeded {
            downloads += 1
        }
        guard event.kind != .setup else {
            lastProblem = event.succeeded ? nil : .failed
            return
        }
        if event.succeeded {
            lastProblem = nil
            lastSynced = end
        } else {
            lastProblem = event.iCloudFull ? .full : .failed
        }
    }

    /// Whether the store should sync now. iCloud that can't be reached for a moment doesn't stop it: sync retries
    /// by itself, and reopening the store would close the screens for nothing.
    var shouldSync: Bool {
        isPremium() && isOn && accountStatus != .noAccount && accountStatus != .restricted
    }

    /// Asks iCloud whether this iPhone is signed in.
    func checkAccount() async {
        accountStatus = await account.currentStatus()
    }

    /// Checks the account, then again each time the person signs in or out, for as long as the app runs.
    func followAccount() async {
        let changes = account.changes()
        await checkAccount()
        for await _ in changes {
            await checkAccount()
        }
    }

    /// Records sync's own events (from whichever store is open) for as long as the app runs.
    func followEvents() async {
        let events = NotificationCenter.default.notifications(
            named: NSPersistentCloudKitContainer.eventChangedNotification
        )
        for await notification in events {
            if let event = SyncEvent(notification) {
                record(event)
            }
        }
    }
}

extension ICloudSync {
    /// The app's sync, following ``PremiumAccess/shared``. In the test host (the scheme sets
    /// `INVOICE_BIRD_TESTS`) it never reaches iCloud and keeps its switch apart from the app's.
    static let shared: ICloudSync = {
        if ProcessInfo.processInfo.environment["INVOICE_BIRD_TESTS"] != nil {
            return offline(suite: "ICloudSyncTestHost")
        }
        return following(account: CloudKitAccount(), defaults: .standard)
    }()

    /// For previews: never iCloud, its own throwaway defaults.
    static var preview: ICloudSync {
        offline(suite: "ICloudSyncPreview")
    }

    private static func offline(suite: String) -> ICloudSync {
        following(account: SignedOutAccount(), defaults: UserDefaults(suiteName: suite) ?? .standard)
    }

    /// Syncs while the app's Premium state says so.
    private static func following(account: any ICloudAccount, defaults: UserDefaults) -> ICloudSync {
        ICloudSync(defaults: defaults, account: account) { PremiumAccess.shared.isPremium }
    }
}

/// An iCloud account that's never signed in, for the test host and previews.
@MainActor
private final class SignedOutAccount: ICloudAccount {
    func currentStatus() async -> ICloudAccountStatus {
        .noAccount
    }

    func changes() -> AsyncStream<Void> {
        AsyncStream { _ in }
    }
}
