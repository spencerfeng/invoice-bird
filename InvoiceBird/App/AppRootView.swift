import SwiftData
import SwiftUI

/// The app once the store is open: on a new iPhone with Premium, Restoring from iCloud…; first-launch setup until
/// it's finished; then the tabs.
struct AppRootView: View {
    let container: ModelContainer
    /// Kept by the app, so it outlives a reopened store.
    @Bindable var navigation: AppNavigation
    var access = PremiumAccess.shared
    var sync = ICloudSync.shared
    @Environment(LiveStore.self) private var store: LiveStore?
    /// Read so a business arriving from iCloud is seen at once.
    @Query private var profiles: [BusinessProfile]

    var body: some View {
        Group {
            if navigation.showsSetup {
                setup
            } else {
                RootView(selection: $navigation.selectedTab)
                    .environment(navigation)
            }
        }
        .onChange(of: restoreSignals, initial: true) { _, signals in navigation.update(signals) }
        // Each download may bring another iPhone's business and rates: one of each is kept. Never while setup is
        // showing, which would restart it; leaving setup tidies what came meanwhile.
        .onChange(of: sync.downloads) {
            if !navigation.showsSetup {
                store?.removeSyncDuplicates()
            }
        }
        .onChange(of: navigation.showsSetup) { _, showing in
            if !showing {
                store?.removeSyncDuplicates()
            }
        }
    }

    @ViewBuilder private var setup: some View {
        switch navigation.restore {
        case .checkingPremium:
            Theme.background.ignoresSafeArea()
        case .restoring:
            RestoringView(offersSetUpNow: navigation.offersSetUpNow) { navigation.setUpWhileWaiting() }
        case nil:
            SetupView(
                context: container.mainContext,
                alwaysStartAtWelcome: navigation.alwaysShowSetup,
                onGoToInvoices: { navigation.leaveSetup(to: .invoices) },
                onCreateFirstInvoice: { navigation.leaveSetup(to: .invoices, creatingInvoice: true) },
            )
        }
    }

    private var restoreSignals: RestoreSignals {
        RestoreSignals(
            premiumKnown: access.isKnown,
            isPremium: access.isPremium,
            syncs: sync.shouldSync,
            caughtUp: sync.hasCaughtUp,
            syncTrouble: sync.hasSyncTrouble || store?.syncWontOpen == true,
            businessFinishedAt: businessFinishedAt,
        )
    }

    /// When the earliest finished business finished setup. While setup shows, asked of the store itself as well as
    /// the query: a download may have saved the business a moment before the query hears of it, and caught up must
    /// never start setup with the business already here.
    private var businessFinishedAt: Date? {
        let saved = navigation.showsSetup ? (try? container.mainContext.fetch(FetchDescriptor<BusinessProfile>())) : nil
        return (profiles + (saved ?? [])).compactMap(\.setupFinishedAt).min()
    }
}

#if DEBUG
    private extension AppNavigation {
        static var alwaysInSetup: AppNavigation {
            AppNavigation(context: AppModelContainer.preview.mainContext, alwaysShowSetup: true)
        }
    }

    #Preview("Root, setup") {
        AppRootView(container: AppModelContainer.preview, navigation: .alwaysInSetup)
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Root, setup, dark") {
        AppRootView(container: AppModelContainer.preview, navigation: .alwaysInSetup)
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }
#endif
