import SwiftData
import SwiftUI

/// The app once the store is open: first-launch setup until it's finished, then the tabs.
struct AppRootView: View {
    let container: ModelContainer
    /// Kept by the app, so it outlives a reopened store.
    @Bindable var navigation: AppNavigation

    var body: some View {
        if navigation.showsSetup {
            SetupView(
                context: container.mainContext,
                alwaysStartAtWelcome: navigation.alwaysShowSetup,
                onGoToInvoices: { navigation.leaveSetup(to: .invoices) },
                onCreateFirstInvoice: { navigation.leaveSetup(to: .invoices, creatingInvoice: true) },
            )
        } else {
            RootView(selection: $navigation.selectedTab)
                .environment(navigation)
        }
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
    }

    #Preview("Root, setup, dark") {
        AppRootView(container: AppModelContainer.preview, navigation: .alwaysInSetup)
            .preferredColorScheme(.dark)
    }
#endif
