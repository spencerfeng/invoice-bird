import Observation
import SwiftData

/// The app's open store, reopened with or without iCloud sync while the app runs (DESIGN.md, iCloud sync): the
/// same store file either way, so switching never moves or loses data.
@Observable
@MainActor
final class LiveStore {
    /// Nil only if it couldn't be opened at all (then ``failure`` says why).
    private(set) var container: ModelContainer?
    private(set) var isSyncing = false
    /// What went wrong when the store couldn't be opened at all, for the error screen.
    private(set) var failure: String?
    /// Goes up when tidying removed something the screens may be showing, so they restart on what's left.
    private(set) var screenRestarts = 0
    /// Sync is wanted but the store with sync wouldn't open: this iPhone's store is open instead, and nothing will
    /// come from iCloud.
    private(set) var syncWontOpen = false

    @ObservationIgnored private let open: @MainActor (Bool) throws -> ModelContainer
    @ObservationIgnored private let opened: @MainActor (Bool) -> Void
    /// Whether sync is wanted, applied once nothing holds the store.
    @ObservationIgnored private var wantsSync: Bool
    /// Screens open that reopening would close: the Premium sheet (You're Premium) and the editors.
    @ObservationIgnored private var holdCount = 0
    /// Tidying that waits for the screens holding the store to close.
    @ObservationIgnored private var waitingTidy: (@MainActor (ModelContext) throws -> Bool)?

    /// `opened` hears of each store as it opens, with whether it syncs, before any screen shows it.
    init(
        sync: Bool,
        opened: @escaping @MainActor (Bool) -> Void = { _ in },
        open: @escaping @MainActor (Bool) throws -> ModelContainer,
    ) {
        self.open = open
        self.opened = opened
        wantsSync = sync
        openStore(sync: sync)
    }

    /// Reopens the store if whether it syncs has changed, once nothing holds it.
    func setSyncing(_ on: Bool) {
        wantsSync = on
        if !on {
            syncWontOpen = false
        }
        reopenIfWanted()
    }

    /// A screen that reopening would close is open, so a reopen waits.
    func hold() {
        holdCount += 1
    }

    /// That screen has closed: a reopen that waited happens now.
    func release() {
        holdCount = max(0, holdCount - 1)
        reopenIfWanted()
        if holdCount == 0, let work = waitingTidy {
            waitingTidy = nil
            tidy(work)
        }
    }

    /// Changes to the store that may remove what a screen shows (de-duplicating after a merge): done only while it
    /// syncs, once nothing holds it, and if `work` removed anything the screens restart.
    func tidy(_ work: @escaping @MainActor (ModelContext) throws -> Bool) {
        guard isSyncing else { return }
        guard holdCount == 0 else {
            waitingTidy = work
            return
        }
        guard let context = container?.mainContext, (try? work(context)) == true else { return }
        screenRestarts += 1
    }

    /// Removes what another iPhone's data duplicated (``SyncDuplicates``), the way ``tidy(_:)`` does.
    func removeSyncDuplicates() {
        tidy { try SyncDuplicates.remove(in: $0) }
    }

    private func reopenIfWanted() {
        guard holdCount == 0, let old = container, wantsSync != isSyncing else { return }
        // Anything not yet saved goes into the file first. The old store stays on screen until the new one is
        // open, so nothing flashes; the file is open twice for that moment, which SQLite allows, and only one of
        // the two ever syncs.
        try? old.mainContext.save()
        openStore(sync: wantsSync)
    }

    /// Opens the store, syncing or not. If it won't open, the store already open stays; at launch, it opens on
    /// this iPhone only instead.
    private func openStore(sync: Bool) {
        do {
            container = try open(sync)
            isSyncing = sync
            failure = nil
            syncWontOpen = wantsSync && !sync
            opened(sync)
        } catch {
            syncWontOpen = sync
            guard container == nil else { return }
            guard sync else {
                failure = String(describing: error)
                return
            }
            openStore(sync: false)
        }
    }
}
