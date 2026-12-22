import InvoiceKit
import SwiftData
import SwiftUI

/// Archived clients (DESIGN.md, Clients): out of the list and picker, invoices kept. Swipe to unarchive; tap for their
/// screen.
struct ArchivedClientsView: View {
    let yourCurrency: Currency?
    /// Pushes the client's screen on the Clients tab's path.
    let open: (Client) -> Void

    @Query(Client.archived) private var archived: [Client]
    @Environment(\.modelContext) private var context

    var body: some View {
        List {
            ForEach(ClientList(clients: archived, today: .now, calendar: .current, search: "").rows) { row in
                ClientListRow(row: row, yourCurrency: yourCurrency) {
                    open(row.client)
                } perform: { action in
                    try row.client.perform(action, in: context)
                }
            }
            // Only with clients to swipe: once the last is unarchived the screen shows its empty view alone.
            if !archived.isEmpty {
                Footnote(text: String(localized: "Swipe left to unarchive. Their invoices are kept either way."))
                    .cardListRow(top: 8, bottom: 24)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Archived")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if archived.isEmpty {
                ContentUnavailableView {
                    Label("No archived clients", systemImage: "archivebox")
                } description: {
                    Text("Clients you archive show here. They stay on their past invoices.")
                }
            }
        }
    }
}

#if DEBUG
    @MainActor private func previewArchived() -> some View {
        let container = AppModelContainer.preview
        if let okafor = try? container.mainContext.fetch(Client.active).first(where: { $0.name == "Okafor Legal" }) {
            okafor.isArchived = true
        }
        return NavigationStack {
            ArchivedClientsView(yourCurrency: Currency(code: "AUD")) { _ in }
        }
        .modelContainer(container)
    }

    #Preview("Archived") {
        previewArchived()
    }

    #Preview("Archived, dark") {
        previewArchived()
            .preferredColorScheme(.dark)
    }
#endif
