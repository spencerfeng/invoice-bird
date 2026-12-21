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
            AppModelContainer.initializeCloudKitSchemaIfAsked()
        #endif
        NavigationBarStyle.apply()
        let sync = ICloudSync.shared
        let store = LiveStore(
            sync: sync.shouldSync,
            opened: { sync.storeReopened(syncing: $0) },
            open: { try AppModelContainer.makeContainer(sync: $0) },
        )
        // Duplicates another iPhone's data brought last time: removed before any screen shows them.
        store.removeSyncDuplicates()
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
                    // Reopening the store (sync turned on or off), or tidying away what they may show, starts the
                    // screens afresh, on the same tab.
                    AppRootView(container: container, navigation: navigation)
                        .id([ObjectIdentifier(container).hashValue, store.screenRestarts])
                        .modelContainer(container)
                        .task(id: ObjectIdentifier(container)) {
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
            // At the top: inside the screens' container, their restart (tidying away the replaced business)
            // closed it at once.
            .businessArrivedAlert(navigation)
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
