import SwiftData
import SwiftUI

@main
struct InvoiceBirdApp: App {
    let store: StoreLaunch

    init() {
        #if DEBUG
            if Self.syncEnabled {
                SyncEventLog.start()
            }
        #endif
        store = StoreLaunch { try AppModelContainer.makeContainer(sync: Self.syncEnabled) }
    }

    /// Whether the store mirrors to iCloud. Premium will decide this in phase 12. Until then a Debug-only
    /// switch turns it on, so sync is tried on real devices throughout development:
    /// `xcrun simctl spawn booted defaults write com.spencerfeng.invoicebird DebugSyncEnabled -bool YES`,
    /// or the `-DebugSyncEnabled YES` launch argument.
    private static var syncEnabled: Bool {
        #if DEBUG
            UserDefaults.standard.bool(forKey: "DebugSyncEnabled")
        #else
            false
        #endif
    }

    /// Debug-only switch for working on setup: every launch opens setup at Welcome, with the saved business
    /// pre-filled (each Finish replaces the tax rates). On by default while setup is being built; phase 6 turns the
    /// default off. Override with the `-DebugAlwaysShowSetup NO` (or YES) launch argument.
    private static var alwaysShowSetup: Bool {
        #if DEBUG
            UserDefaults.standard.object(forKey: "DebugAlwaysShowSetup") as? Bool ?? true
        #else
            false
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                switch store {
                case let .ready(container):
                    AppRootView(container: container, alwaysShowSetup: Self.alwaysShowSetup)
                        .modelContainer(container)
                case let .failed(reason):
                    StoreErrorView(reason: reason)
                }
            }
            .tint(Theme.accent)
        }
    }
}
