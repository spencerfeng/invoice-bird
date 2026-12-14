import SwiftData
import SwiftUI

/// The app once the store is open: first-launch setup until it's finished, then the tabs.
struct AppRootView: View {
    let container: ModelContainer
    private let alwaysShowSetup: Bool
    @State private var navigation: AppNavigation

    init(container: ModelContainer, alwaysShowSetup: Bool = false) {
        self.container = container
        self.alwaysShowSetup = alwaysShowSetup
        _navigation = State(initialValue: AppNavigation(
            context: container.mainContext,
            alwaysShowSetup: alwaysShowSetup,
        ))
    }

    var body: some View {
        if navigation.showsSetup {
            SetupView(
                context: container.mainContext,
                alwaysStartAtWelcome: alwaysShowSetup,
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
    #Preview("Root, setup") {
        AppRootView(container: AppModelContainer.preview, alwaysShowSetup: true)
    }

    #Preview("Root, setup, dark") {
        AppRootView(container: AppModelContainer.preview, alwaysShowSetup: true)
            .preferredColorScheme(.dark)
    }
#endif
