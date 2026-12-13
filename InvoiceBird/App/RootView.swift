import SwiftUI

/// The tab bar: Invoices, Clients, Settings.
struct RootView: View {
    @State private var selection = AppTab.invoices

    var body: some View {
        TabView(selection: $selection) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Tab(value: tab) {
                    screen(for: tab)
                } label: {
                    Label {
                        Text(tab.title)
                    } icon: {
                        Image(systemName: tab.systemImage)
                    }
                }
            }
        }
    }

    @ViewBuilder private func screen(for tab: AppTab) -> some View {
        switch tab {
        case .invoices: InvoicesView()
        case .clients: ClientsView()
        case .settings: SettingsView()
        }
    }
}

#Preview("App") {
    RootView()
}

#Preview("App, dark") {
    RootView()
        .preferredColorScheme(.dark)
}
