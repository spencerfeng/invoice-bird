import SwiftUI

/// The tab bar: Home, Invoices, Clients, Settings.
struct RootView: View {
    @Binding var selection: AppTab

    var body: some View {
        TabView(selection: $selection) {
            ForEach(AppTab.allCases, id: \.self) { tab in
                Tab(value: tab) {
                    screen(for: tab)
                        .environment(\.tabIsShowing, tab == selection)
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
        case .home: HomeView()
        case .invoices: InvoicesView()
        case .clients: ClientsView()
        case .settings: SettingsView()
        }
    }
}

#Preview("App") {
    RootView(selection: .constant(.home))
}

#Preview("App, dark") {
    RootView(selection: .constant(.home))
        .preferredColorScheme(.dark)
}
