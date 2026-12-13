import InvoiceKit
import SwiftData
import SwiftUI

/// Archived clients (DESIGN.md, Clients): out of the list and the New invoice picker, their invoices kept. Swipe
/// to unarchive; tap to see or edit the details.
struct ArchivedClientsView: View {
    let yourCurrency: Currency?
    let businessCountry: String

    @Query(Client.archived) private var archived: [Client]
    @Environment(\.modelContext) private var context
    @State private var editing: ClientEditTarget?

    var body: some View {
        List {
            ForEach(ClientList(clients: archived, today: .now, calendar: .current, search: "").rows) { row in
                ClientListRow(row: row, yourCurrency: yourCurrency) {
                    editing = .edit(row.client)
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
        .sheet(item: $editing) { target in
            ClientEditView(target: target, context: context, businessCountry: businessCountry)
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
            ArchivedClientsView(yourCurrency: Currency(code: "AUD"), businessCountry: "AU")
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
