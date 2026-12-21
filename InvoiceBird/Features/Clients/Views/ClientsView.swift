import InvoiceKit
import SwiftData
import SwiftUI

/// The client list (board Clients): search in the bar (pulled down from under the title, as on Invoices), a card per
/// client, swipe left to delete or archive, and the archived clients behind a link at the bottom. + adds a client;
/// tapping one opens its screen, and from there its invoices. On the iPhone Duo's inner screen (regular width) the list
/// sits beside the selected client's screen (or Archived), with "No client selected" until one is tapped.
struct ClientsView: View {
    @Query(Client.active) private var clients: [Client]
    @Query(Client.archived) private var archived: [Client]
    /// Every invoice, so a client's invoice pushed here shows only while it's still there.
    @Query private var invoices: [Invoice]
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    @State private var search = ""
    @State private var editing: ClientEditTarget?
    /// Every push goes through this one path, with every destination declared here: mixing a pushed item with
    /// pushed values made tapping a client's invoice push the client again on top.
    @State private var path = NavigationPath()
    /// The client beside the list on the iPhone Duo's inner screen. Kept while folded too (it follows the client
    /// pushed on the phone's stack), so folding or unfolding keeps the same client open.
    @State private var selection = SplitSelection<Client>()
    /// Archived, beside the list, when no client is selected.
    @State private var showsArchived = false
    /// What's pushed in the detail column: a client's invoice, or a client opened from Archived.
    @State private var detailPath = NavigationPath()
    /// The selected client's invoice open on top of their screen, so folding or unfolding keeps it open too.
    @State private var openInvoice = SplitSelection<Invoice>()
    @State private var columns = NavigationSplitViewVisibility.all
    /// Edit and New Invoice for This Client, presented here so folding or unfolding doesn't close them.
    @State private var sheets = DetailSheets()
    /// Folding with the client's invoice open: it's pushed once the client's screen has appeared
    /// (``SplitSelection/fold``), found again then, so one deleted meanwhile is simply not pushed.
    @State private var pushesInvoiceAfterFold = false
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.tabIsShowing) private var tabIsShowing
    /// Folding or unfolding while this tab is in the background waits until it shows.
    @State private var backgroundFold = BackgroundFold()

    var body: some View {
        Group {
            if sizeClass == .regular {
                split
            } else {
                stack
            }
        }
        .onChange(of: sizeClass) {
            if backgroundFold.sizeClassChanged(tabShowing: tabIsShowing) {
                followSizeClass()
            }
        }
        .onChange(of: tabIsShowing) { _, showing in
            if showing, backgroundFold.tabShown() {
                // On the next turn: a stack rebuilt in the same update as the tab shows lost the invoice's back and ⋯.
                Task { followSizeClass() }
            }
        }
        // The client or invoice open here deleted elsewhere, such as on another device: back to the list (beside
        // it, the client's screen when only the invoice went). The pushed screens show nothing meanwhile, so none
        // reads the deleted model.
        .onChange(of: selection.isGone(from: clients + archived) || openInvoice.isGone(from: invoices)) { _, gone in
            if gone {
                closeDeleted()
            }
        }
        .sheet(item: $editing) { target in
            ClientEditView(target: target, context: context, businessCountry: businessCountry)
        }
        .detailSheets(sheets, settings: business, onDeleteClient: delete)
    }

    /// Folding: the phone's stack opens on the client (or Archived) that was beside the list, with the client's
    /// invoice pushed on top, once the client's screen shows, if one was open. Unfolding keeps what the stack was
    /// showing, a client before Archived, and the client's invoice; anything else pushed is left behind.
    private func followSizeClass() {
        if sizeClass == .regular {
            pushesInvoiceAfterFold = false
            if selection.id != nil {
                showsArchived = false
            }
            detailPath = selection.id == nil ? NavigationPath() : openInvoice.stackPath(in: selectedInvoices)
            // The split view sets this to the detail alone as it goes away on folding; unfolded, the list shows.
            columns = .all
        } else {
            let fold = selection.fold(
                in: clients + archived,
                otherwise: showsArchived ? ArchivedClientsRoute() : nil,
                then: openInvoice,
                in: selectedInvoices,
            )
            path = fold.path
            pushesInvoiceAfterFold = fold.next != nil
        }
    }

    /// The iPhone, and the iPhone Duo folded: the list, with a client pushed on top.
    private var stack: some View {
        NavigationStack(path: $path) {
            listScreen(splitting: false)
                .navigationDestination(for: Client.self) { client in
                    if (clients + archived).lists(client) {
                        ClientDetailView(client: client, settings: business, onDelete: delete)
                            .onAppear {
                                selection.select(client)
                                if pushesInvoiceAfterFold {
                                    pushesInvoiceAfterFold = false
                                    if let invoice = openInvoice.model(in: client.invoices ?? []) {
                                        path.append(invoice)
                                        return
                                    }
                                }
                                // Back on the client's screen: no invoice of theirs is open.
                                openInvoice.clear()
                            }
                    }
                }
                .detailDestinations(business, listing: invoices, context: context) { openInvoice.select($0) }
                .navigationDestination(for: ArchivedClientsRoute.self) { _ in
                    ArchivedClientsView(yourCurrency: yourCurrency) { path.append($0) }
                        .onAppear {
                            selection.clear()
                            showsArchived = true
                        }
                }
        }
        .onChange(of: path.isEmpty) { _, isEmpty in
            if isEmpty {
                selection.clear()
                showsArchived = false
                openInvoice.clear()
            }
        }
    }

    /// The iPhone Duo's inner screen: the list beside the selected client (or Archived), with the system's sidebar
    /// button.
    private var split: some View {
        NavigationSplitView(columnVisibility: $columns) {
            listScreen(splitting: true)
                .navigationSplitViewColumnWidth(SplitColumns.listWidth)
        } detail: {
            NavigationStack(path: $detailPath) {
                Group {
                    if let client = selection.model(in: clients + archived) {
                        ClientDetailView(client: client, settings: business, onDelete: delete)
                    } else if showsArchived {
                        ArchivedClientsView(yourCurrency: yourCurrency) { detailPath.append($0) }
                    } else {
                        NothingSelectedView(title: "No client selected", systemImage: "person")
                    }
                }
                .navigationDestination(for: Client.self) { client in
                    if (clients + archived).lists(client) {
                        ClientDetailView(client: client, settings: business, onDelete: delete)
                    }
                }
                .detailDestinations(business, listing: invoices, context: context) { openInvoice.select($0) }
                // Beside the list, the bar keeps Edit and ⋯ in place as the screen scrolls: minimized, it stayed
                // minimized for the next selection, which then opened without them.
                .toolbarMinimizationBehavior(.never, for: .navigationBar)
            }
            // A new stack for each client (and for Archived): the screen keeps its sheets in its own state, and the
            // bar starts expanded rather than as the last client's scroll left it.
            .id(DetailIdentity(client: selection.id, showsArchived: showsArchived))
            // Back on the client's screen (or another client's): no invoice of theirs is open.
            .onChange(of: detailPath.isEmpty) { _, isEmpty in
                if isEmpty {
                    openInvoice.clear()
                }
            }
        }
        .navigationSplitViewStyle(.balanced)
        // The stack from before unfolding is stale: folding again would show it, and its screens would select their
        // client and invoice before the stack is built from the selection.
        .onAppear { path = NavigationPath() }
    }

    private func listScreen(splitting: Bool) -> some View {
        Group {
            if clients.isEmpty, archived.isEmpty {
                ContentUnavailableView {
                    Label("No clients yet", systemImage: "person")
                } description: {
                    Text("Tap + to add your first client.")
                }
            } else {
                list(splitting: splitting)
            }
        }
        .screenTitle("Clients", plusLabel: "New Client", displayMode: splitting ? .inlineLarge : .large) {
            editing = .new
        }
    }

    private func select(_ client: Client) {
        selection.select(client)
        showsArchived = false
        detailPath = NavigationPath()
    }

    private func showArchived() {
        selection.clear()
        showsArchived = true
        detailPath = NavigationPath()
    }

    private func list(splitting: Bool) -> some View {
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
                ClientListRow(
                    row: row,
                    yourCurrency: yourCurrency,
                    isSelected: splitting && selection.isSelected(row.client),
                ) {
                    if splitting {
                        select(row.client)
                    } else {
                        path.append(row.client)
                    }
                } perform: { action in
                    if action == .delete, selection.isSelected(row.client) {
                        deleteSelected(row.client)
                    } else {
                        try row.client.perform(action, in: context)
                    }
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
                Group {
                    if splitting {
                        Button(action: showArchived) { archivedCard(splitting: true) }
                    } else {
                        NavigationLink(value: ArchivedClientsRoute()) { archivedCard(splitting: false) }
                            .navigationLinkIndicatorVisibility(.hidden)
                    }
                }
                .buttonStyle(.plain)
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

    /// Selected only beside the list: on the phone nothing in the list is ever shown as selected.
    private func archivedCard(splitting: Bool) -> some View {
        Card {
            SettingsRow(title: "Archived", value: archived.count.formatted(), showsChevron: true)
        }
        .selectedCard(splitting && showsArchived && selection.id == nil)
    }

    private func closeDeleted() {
        if selection.isGone(from: clients + archived) {
            selection.clear()
        }
        openInvoice.clear()
        path = NavigationPath()
        detailPath = NavigationPath()
    }

    /// Swiping Delete on the client open beside the list: as from its own screen, the screen goes first, without
    /// animation, and the client on the next turn.
    private func deleteSelected(_ client: Client) {
        var closing = Transaction()
        closing.disablesAnimations = true
        withTransaction(closing) {
            selection.clear()
            detailPath = NavigationPath()
        }
        Task {
            try? client.perform(.delete, in: context)
        }
    }

    /// Deleting a client from its own screen: that screen closes first, without animation so nothing still shows
    /// the client, and the client is deleted on the next turn. Beside the list, a client opened from Archived is
    /// popped; the selected client goes back to the placeholder.
    private func delete(_ client: Client) {
        var closing = Transaction()
        closing.disablesAnimations = true
        withTransaction(closing) {
            if sizeClass == .regular {
                if detailPath.isEmpty {
                    selection.clear()
                } else {
                    detailPath.removeLast()
                }
            } else if !path.isEmpty {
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

    /// The selected client's invoices, where their open invoice is found.
    private var selectedInvoices: [Invoice] {
        selection.model(in: clients + archived)?.invoices ?? []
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

/// What the detail column shows beside the client list, so it gets a new stack when that changes.
private struct DetailIdentity: Hashable {
    let client: PersistentIdentifier?
    let showsArchived: Bool
}

private extension View {
    /// Where a client's screen links: its invoices, and Your business from an invoice's Add address. `opened` is
    /// told which invoice is showing; an invoice shows only while it's among `invoices`.
    func detailDestinations(
        _ business: BusinessProfile?,
        listing invoices: [Invoice],
        context: ModelContext,
        opened: @escaping (Invoice) -> Void,
    ) -> some View {
        yourBusinessDestination(business, context: context)
            .navigationDestination(for: Invoice.self) { invoice in
                if let business, invoices.lists(invoice) {
                    InvoiceDetailView(invoice: invoice, settings: business, context: context)
                        .onAppear { opened(invoice) }
                }
            }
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

    #Preview("Clients, iPhone Duo unfolded", traits: .duoUnfolded) {
        ClientsView()
            .modelContainer(AppModelContainer.preview)
            .duoUnfoldedSizeClasses()
    }
#endif
