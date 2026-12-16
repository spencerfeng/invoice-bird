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
                switch store {
                case let .ready(container):
                    AppRootView(container: container, alwaysShowSetup: Self.alwaysShowSetup(in: .standard))
                        .modelContainer(container)
                        .task { await PremiumAccess.shared.start() }
                        .task {
                            FreeInvoiceCounter.shared.recordInvoicesMadeThisMonth(
                                in: container.mainContext,
                                today: .now,
                            )
                            await FreeInvoiceCounter.shared.followICloud()
                        }
                case let .failed(reason):
                    StoreErrorView(reason: reason)
                }
            }
            .tint(Theme.accent)
        }
    }
}
