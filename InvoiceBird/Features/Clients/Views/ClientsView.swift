import SwiftUI

/// The client list. Phase 6 fills it and adds the + for a new client; until then it is left out, so no button
/// does nothing.
struct ClientsView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("No clients yet", systemImage: "person")
            } description: {
                Text("Your clients will appear here.")
            }
            .screenTitle("Clients")
        }
    }
}

#Preview("Clients, empty") {
    ClientsView()
}
