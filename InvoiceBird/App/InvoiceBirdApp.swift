import SwiftData
import SwiftUI

@main
struct InvoiceBirdApp: App {
    let container: ModelContainer

    init() {
        #if DEBUG
            if Self.syncEnabled {
                SyncEventLog.start()
            }
        #endif
        do {
            container = try AppModelContainer.makeContainer(sync: Self.syncEnabled)
        } catch {
            // The store can't open at all. Phase 4's shell replaces this with an error screen.
            fatalError("Couldn't open the Invoice Bird store: \(error)")
        }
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

    var body: some Scene {
        WindowGroup {
            HomeView()
        }
        .modelContainer(container)
    }
}
