import SwiftData
import SwiftUI

@main
struct InvoiceBirdApp: App {
    @State private var store: LiveStore
    @State private var navigation: AppNavigation?
    private let sync = ICloudSync.shared
    @Environment(\.scenePhase) private var scenePhase

    init() {
        #if DEBUG
            SyncEventLog.start()
        #endif
        let store = LiveStore(sync: ICloudSync.shared.shouldSync) { try AppModelContainer.makeContainer(sync: $0) }
        _store = State(initialValue: store)
        _navigation = State(initialValue: store.container.map {
            AppNavigation(context: $0.mainContext, alwaysShowSetup: Self.alwaysShowSetup(in: .standard))
        })
    }

    /// Debug-only switch for working on setup: every launch opens setup at Welcome, with the saved business
    /// pre-filled (each Finish replaces the tax rates). Off by default, so the app opens to its tabs with its
    /// data; turn it on with the `-DebugAlwaysShowSetup YES` launch argument. Always off in Release.
    static func alwaysShowSetup(in defaults: UserDefaults) -> Bool {
        #if DEBUG
            defaults.bool(forKey: "DebugAlwaysShowSetup")
        #else
            false
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let container = store.container, let navigation {
                    // Reopening the store (sync turned on or off) starts the screens afresh on the new one,
                    // on the same tab.
                    AppRootView(container: container, navigation: navigation)
                        .id(ObjectIdentifier(container))
                        .modelContainer(container)
                        .task(id: ObjectIdentifier(container)) {
                            sync.storeReopened(syncing: store.isSyncing)
                            FreeInvoiceCounter.shared.recordInvoicesMadeThisMonth(
                                in: container.mainContext,
                                today: .now,
                            )
                        }
                } else if let failure = store.failure {
                    StoreErrorView(reason: failure)
                } else {
                    Theme.background.ignoresSafeArea()
                }
            }
            .environment(store)
            .tint(Theme.accent)
            .task { await PremiumAccess.shared.start() }
            .task { await FreeInvoiceCounter.shared.followICloud() }
            .task { await sync.followAccount() }
            .task { await sync.followEvents() }
            .onChange(of: sync.shouldSync) { _, on in store.setSyncing(on) }
            // Back on screen: iCloud may have been signed out of, or come back, meanwhile.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    Task { await sync.checkAccount() }
                }
            }
        }
    }
}
