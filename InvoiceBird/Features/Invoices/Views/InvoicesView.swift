import InvoiceKit
import SwiftData
import SwiftUI

/// Invoices (board Invoices, without its summary card, which is Home since 2026-12-20): + for a new invoice, search
/// in the bar (pulled down from under the title, as in Mail), the status chips and the invoices, newest first. Tap one
/// for its screen. Home's tiles open it on a chip. On the iPhone Duo's inner screen (regular width) the list sits
/// beside the selected invoice's screen, with "No invoice selected" until one is tapped.
struct InvoicesView: View {
    @Query private var invoices: [Invoice]
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    /// Nil in previews; set at the root, where Home's tiles ask for a chip.
    @Environment(AppNavigation.self) private var navigation: AppNavigation?
    @State private var path = NavigationPath()
    /// The invoice beside the list on the iPhone Duo's inner screen. Kept while folded too (it follows the invoice
    /// pushed on the phone's stack), so folding or unfolding keeps the same invoice open.
    @State private var selection = SplitSelection<Invoice>()
    /// What's pushed in the detail column on top of the selected invoice, such as Your business.
    @State private var detailPath = NavigationPath()
    @State private var columns = NavigationSplitViewVisibility.all
    /// Edit and Duplicate, presented here so folding or unfolding doesn't close them.
    @State private var sheets = DetailSheets()
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.tabIsShowing) private var tabIsShowing
    /// Folding or unfolding while this tab is in the background waits until it shows.
    @State private var backgroundFold = BackgroundFold()
    @State private var creatingInvoice = false
    @State private var filter = InvoiceFilter.all
    @State private var search = ""
    @State private var searching = false
    /// Kept current, so Overdue and "edited today" move on while the app stays open.
    @State private var today = Date.now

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
        // A Home tile: back to the list, on its chip, with the search closed and nothing open.
        .onChange(of: navigation?.requestedInvoiceFilter, initial: true) {
            guard let chip = navigation?.takeInvoiceFilterRequest() else { return }
            filter = chip
            search = ""
            searching = false
            path = NavigationPath()
            selection.clear()
            detailPath = NavigationPath()
            columns = .all
        }
        .keepsCurrentDay($today)
        .newInvoiceFlow(isRequested: $creatingInvoice)
        .detailSheets(sheets, settings: profiles.current)
    }

    /// Folding: the phone's stack opens on the invoice that was beside the list. Unfolding keeps the selection the
    /// stack was following; anything pushed on top of it is left behind.
    private func followSizeClass() {
        if sizeClass == .regular {
            detailPath = NavigationPath()
            // The split view sets this to the detail alone as it goes away on folding; unfolded, the list shows.
            columns = .all
        } else {
            path = selection.stackPath(in: invoices)
        }
    }

    /// The iPhone, and the iPhone Duo folded: the list, with an invoice pushed on top.
    private var stack: some View {
        NavigationStack(path: $path) {
            listScreen(splitting: false)
                .yourBusinessDestination(profiles.current, context: context)
                .navigationDestination(for: Invoice.self) { invoice in
                    // Only while it's still there, so an invoice deleted elsewhere is never read.
                    if let settings = profiles.current, invoices.lists(invoice) {
                        InvoiceDetailView(invoice: invoice, settings: settings, context: context)
                            .onAppear { selection.select(invoice) }
                    }
                }
        }
        // The invoice open here deleted elsewhere, such as on another device: back to the list.
        .onChange(of: selection.isGone(from: invoices)) { _, gone in
            if gone {
                path = NavigationPath()
                selection.clear()
            }
        }
        .onChange(of: path.isEmpty) { _, isEmpty in
            if isEmpty {
                selection.clear()
            }
        }
    }

    /// The iPhone Duo's inner screen: the list beside the selected invoice, with the system's sidebar button.
    private var split: some View {
        NavigationSplitView(columnVisibility: $columns) {
            listScreen(splitting: true)
                .navigationSplitViewColumnWidth(SplitColumns.listWidth)
        } detail: {
            NavigationStack(path: $detailPath) {
                Group {
                    if let invoice = selection.model(in: invoices), let settings = profiles.current {
                        InvoiceDetailView(invoice: invoice, settings: settings, context: context) {
                            // Delete: the placeholder, without animation, and the invoice goes once the screen has.
                            var closing = Transaction()
                            closing.disablesAnimations = true
                            withTransaction(closing) { selection.clear() }
                        }
                    } else {
                        NothingSelectedView(title: "No invoice selected", systemImage: "doc.text")
                    }
                }
                .yourBusinessDestination(profiles.current, context: context)
                // Beside the list, the bar keeps Edit and ⋯ in place as the screen scrolls: minimized, it stayed
                // minimized for the next selection, which then opened without them.
                .toolbarMinimizationBehavior(.never, for: .navigationBar)
            }
            // A new stack for each invoice: the screen keeps its invoice in its own state, and the bar starts
            // expanded rather than as the last invoice's scroll left it.
            .id(selection.id)
        }
        .navigationSplitViewStyle(.balanced)
        // The stack from before unfolding is stale: folding again would show it, and its invoice's screen would
        // select that invoice before the stack is built from the selection.
        .onAppear { path = NavigationPath() }
    }

    private func listScreen(splitting: Bool) -> some View {
        Group {
            if invoices.isEmpty {
                NoInvoicesView()
            } else {
                list(splitting: splitting)
            }
        }
        .screenTitle(
            "Invoices",
            plusLabel: "New Invoice",
            showsPlus: profiles.current != nil,
            displayMode: splitting ? .inlineLarge : .large,
        ) {
            creatingInvoice = true
        }
    }

    private func select(_ invoice: Invoice) {
        selection.select(invoice)
        detailPath = NavigationPath()
    }

    private func list(splitting: Bool) -> some View {
        let list = InvoiceList(invoices: invoices, filter: filter, search: search, today: today, calendar: .current)
        return List {
            FilterChips(selection: $filter)
                .cardListRow(top: 4, bottom: 4)
            if list.rows.isEmpty {
                Group {
                    if search.trimmingCharacters(in: .whitespaces).isEmpty {
                        EmptyStateCard(title: filter.emptyTitle, message: filter.emptyMessage)
                    } else {
                        ContentUnavailableView.search(text: search)
                    }
                }
                .cardListRow()
            }
            ForEach(list.rows) { row in
                if splitting {
                    Button { select(row.invoice) } label: {
                        InvoiceRow(row: row)
                            .selectedCard(selection.isSelected(row.invoice))
                    }
                    .buttonStyle(.plain)
                    .cardListRow()
                } else {
                    NavigationLink(value: row.invoice) {
                        InvoiceRow(row: row)
                    }
                    .navigationLinkIndicatorVisibility(.hidden)
                    .cardListRow()
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .readableListMargins()
        .scrollDismissesKeyboard(.interactively)
        .searchable(
            text: $search,
            isPresented: $searching,
            placement: .navigationBarDrawer,
            prompt: "Search client or number",
        )
        // Names and invoice numbers: nothing to correct or capitalise.
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
    }
}

/// All, Draft, Unpaid, Overdue: the chosen one filled in the text colour, the rest as white cards.
private struct FilterChips: View {
    @Binding var selection: InvoiceFilter

    var body: some View {
        HStack(spacing: 8) {
            ForEach(InvoiceFilter.allCases, id: \.self) { filter in
                let isOn = filter == selection
                Button { selection = filter } label: {
                    Text(filter.title)
                        .font(.footnote.weight(.semibold))
                        .padding(.horizontal, 14)
                        .frame(minHeight: 32)
                        .foregroundStyle(isOn ? Theme.background : Color.primary)
                        .background(isOn ? Color(uiColor: .label) : Theme.card, in: .capsule)
                        .overlay { Capsule().strokeBorder(isOn ? .clear : Theme.line, lineWidth: 1) }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
            Spacer()
        }
    }
}

extension InvoiceFilter {
    /// What an empty filter says when nothing is being searched, under the chips (``EmptyStateCard``).
    var emptyTitle: LocalizedStringKey {
        switch self {
        case .all: "No invoices yet"
        case .draft: "No drafts"
        case .unpaid: "Nothing unpaid"
        case .overdue: "Nothing overdue"
        }
    }

    /// The line under it: what the filter would show.
    var emptyMessage: LocalizedStringKey {
        switch self {
        case .all: "Tap + to make your first invoice."
        case .draft: "Invoices you haven't sent yet show here."
        case .unpaid: "Sent invoices you haven't marked paid show here."
        case .overdue: "Sent invoices past their due date show here."
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .all: "All"
        case .draft: "Draft"
        case .unpaid: "Unpaid"
        case .overdue: "Overdue"
        }
    }
}

#if DEBUG
    #Preview("Invoices, empty") {
        InvoicesView()
            .modelContainer(try! AppModelContainer.inMemory()) // swiftlint:disable:this force_try
    }

    #Preview("Invoices") {
        InvoicesView()
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Invoices, dark") {
        InvoicesView()
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }

    #Preview("Invoices, iPhone Duo unfolded", traits: .duoUnfolded) {
        InvoicesView()
            .modelContainer(AppModelContainer.preview)
            .duoUnfoldedSizeClasses()
    }
#endif
