import InvoiceKit
import SwiftData
import SwiftUI

/// Archived clients (DESIGN.md, Clients): out of the list and the New invoice picker, their invoices kept. Swipe
/// to unarchive; tap one for their screen.
struct ArchivedClientsView: View {
    let yourCurrency: Currency?

    @Query(Client.archived) private var archived: [Client]
    @Environment(\.modelContext) private var context
    @State private var opened: Client?

    var body: some View {
        List {
            ForEach(ClientList(clients: archived, today: .now, calendar: .current, search: "").rows) { row in
                ClientListRow(row: row, yourCurrency: yourCurrency) {
                    opened = row.client
                } perform: { action in
                    try row.client.perform(action, in: context)
                }
            }
            Footnote(text: String(localized: "Swipe left to unarchive. Their invoices are kept either way."))
                .cardListRow(top: 8, bottom: 24)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle("Archived")
        .navigationBarTitleDisplayMode(.inline)
        .overlay {
            if archived.isEmpty {
                ContentUnavailableView("No archived clients", systemImage: "archivebox")
            }
        }
        .navigationDestination(item: $opened) { client in
            ClientDetailView(client: client, settings: try? BusinessProfile.current(in: context))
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
            ArchivedClientsView(yourCurrency: Currency(code: "AUD"))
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
