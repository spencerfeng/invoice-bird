import InvoiceKit
import SwiftData
import SwiftUI

/// The client list (board Clients): search, a card per client, swipe left to delete or archive, and the
/// archived clients behind a link at the bottom. + adds a client; tapping one edits it.
struct ClientsView: View {
    @Query(Client.active) private var clients: [Client]
    @Query(Client.archived) private var archived: [Client]
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    @State private var search = ""
    @State private var editing: ClientEditTarget?

    var body: some View {
        NavigationStack {
            Group {
                if clients.isEmpty, archived.isEmpty {
                    ContentUnavailableView {
                        Label("No clients yet", systemImage: "person")
                    } description: {
                        Text("Tap + to add your first client.")
                    }
                } else {
                    list
                }
            }
            .screenTitle("Clients") {
                AddButton(title: "New client") { editing = .new }
            }
            .navigationDestination(for: ArchivedClientsRoute.self) { _ in
                ArchivedClientsView(yourCurrency: yourCurrency, businessCountry: businessCountry)
            }
        }
        .sheet(item: $editing) { target in
            ClientEditView(target: target, context: context, businessCountry: businessCountry)
        }
    }

    private var list: some View {
        let rows = ClientList(clients: clients, today: .now, calendar: .current, search: search).rows
        return List {
            SearchField(text: $search)
                .cardListRow(top: 6, bottom: 10)
            if rows.isEmpty, !clients.isEmpty {
                ContentUnavailableView.search(text: search)
                    .cardListRow()
            }
            ForEach(rows) { row in
                ClientListRow(row: row, yourCurrency: yourCurrency) {
                    editing = .edit(row.client)
                } perform: { action in
                    try row.client.perform(action, in: context)
                }
            }
            Footnote(
                text: String(
                    localized: "Tap a client to edit them. Swipe left to delete or archive; archived clients stay on past invoices." // swiftlint:disable:this line_length
                )
            )
            .cardListRow(top: 8, bottom: 8)
            if !archived.isEmpty {
                NavigationLink(value: ArchivedClientsRoute()) {
                    Text("Archived (\(archived.count))")
                        .font(.subheadline)
                        .foregroundStyle(Theme.accent)
                }
                .cardListRow(top: 4, bottom: 24)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
    }

    private var yourCurrency: Currency? {
        profiles.first.flatMap { Currency(code: $0.currencyCode) }
    }

    private var businessCountry: String {
        profiles.first?.countryCode ?? ""
    }
}

/// The Archived link's destination.
struct ArchivedClientsRoute: Hashable {}

/// The board's search box: a white card with a hairline border, 42 pt tall.
private struct SearchField: View {
    @Binding var text: String

    var body: some View {
        TextField("Search clients", text: $text, prompt: Text("Search name or email"))
            .font(.subheadline)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .submitLabel(.search)
            .padding(.horizontal, Theme.rowPadding)
            .frame(minHeight: 42)
            .background(Theme.card, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line, lineWidth: 1) }
    }
}

extension View {
    /// A list row drawn as its own card on the page background: no separator, 16 pt from the screen's edges.
    func cardListRow(top: CGFloat = 4, bottom: CGFloat = 4) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}

#if DEBUG
    #Preview("Clients") {
        ClientsView()
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Clients, dark") {
        ClientsView()
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }
#endif
