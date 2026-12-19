import InvoiceKit
import SwiftData
import SwiftUI

/// The client list (board Clients): search in the bar (pulled down from under the title, as on Invoices), a card per
/// client, swipe left to delete or archive, and the archived clients behind a link at the bottom. + adds a client;
/// tapping one opens its screen, and from there its invoices.
struct ClientsView: View {
    @Query(Client.active) private var clients: [Client]
    @Query(Client.archived) private var archived: [Client]
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    @State private var search = ""
    @State private var editing: ClientEditTarget?
    /// Every push goes through this one path, with every destination declared here: mixing a pushed item with
    /// pushed values made tapping a client's invoice push the client again on top.
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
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
            .screenTitle("Clients", plusLabel: "New client") { editing = .new }
            .navigationDestination(for: Client.self) { client in
                ClientDetailView(client: client, settings: business, onDelete: delete)
            }
            .yourBusinessDestination(business, context: context)
            .navigationDestination(for: Invoice.self) { invoice in
                if let business {
                    InvoiceDetailView(invoice: invoice, settings: business, context: context)
                }
            }
            .navigationDestination(for: ArchivedClientsRoute.self) { _ in
                ArchivedClientsView(yourCurrency: yourCurrency) { path.append($0) }
            }
        }
        .sheet(item: $editing) { target in
            ClientEditView(target: target, context: context, businessCountry: businessCountry)
        }
    }

    private var list: some View {
        let rows = ClientList(clients: clients, today: .now, calendar: .current, search: search).rows
        return List {
            if clients.isEmpty {
                // Every client is archived: they're behind the link below.
                EmptyStateCard(
                    systemImage: "person",
                    title: "No clients",
                    message: "Tap + to add one. Archived clients are below.",
                )
                .cardListRow()
            } else if rows.isEmpty {
                ContentUnavailableView.search(text: search)
                    .cardListRow()
            }
            ForEach(rows) { row in
                ClientListRow(row: row, yourCurrency: yourCurrency) {
                    path.append(row.client)
                } perform: { action in
                    try row.client.perform(action, in: context)
                }
            }
            // Only with clients to tap and swipe.
            if !clients.isEmpty {
                Footnote(
                    text: String(
                        localized: "Tap a client to see their invoices and start a new one. Swipe left to delete or archive; archived clients stay on past invoices." // swiftlint:disable:this line_length
                    )
                )
                .cardListRow(top: 8, bottom: 8)
            }
            if !archived.isEmpty {
                // A card row like Settings' (decided with Spencer, 2026-12-18): its words line up with the cards'.
                NavigationLink(value: ArchivedClientsRoute()) {
                    Card {
                        SettingsRow(title: "Archived", value: archived.count.formatted(), showsChevron: true)
                    }
                }
                .buttonStyle(.plain)
                .navigationLinkIndicatorVisibility(.hidden)
                .cardListRow(top: 4, bottom: 24)
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .readableListMargins()
        .scrollDismissesKeyboard(.interactively)
        .searchable(text: $search, placement: .navigationBarDrawer, prompt: "Search name or email")
        // Names and emails: nothing to correct or capitalise.
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
    }

    /// Deleting a client from its own screen: that screen closes first, without animation so nothing still shows
    /// the client, and the client is deleted on the next turn.
    private func delete(_ client: Client) {
        var closing = Transaction()
        closing.disablesAnimations = true
        withTransaction(closing) {
            if !path.isEmpty {
                path.removeLast()
            }
        }
        Task {
            try? client.perform(.delete, in: context)
        }
    }

    private var business: BusinessProfile? {
        profiles.current
    }

    private var yourCurrency: Currency? {
        business.flatMap { Currency(code: $0.currencyCode) }
    }

    private var businessCountry: String {
        business?.countryCode ?? ""
    }
}

/// The Archived link's destination.
struct ArchivedClientsRoute: Hashable {}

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

    #Preview("Clients, iPhone Duo unfolded", traits: .duoUnfolded) {
        ClientsView()
            .modelContainer(AppModelContainer.preview)
            .duoUnfoldedSizeClasses()
    }
#endif
