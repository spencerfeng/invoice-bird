import SwiftData
import SwiftUI

/// Restoring from iCloud on a new iPhone with Premium, setup until it's finished, then the tabs.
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
        // A download may bring another iPhone's business and rates; one of each is kept. Not while setup shows, which
        // would restart it; leaving setup tidies up.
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
                onGoToHome: { navigation.leaveSetup() },
                onCreateFirstInvoice: { navigation.leaveSetup(creatingInvoice: true) },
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

    /// When the earliest business finished setup. During setup the store is asked too: a download may save the business
    /// before the query hears of it, and setup must never start with the business already here.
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
