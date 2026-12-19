import InvoiceKit
import SwiftData
import SwiftUI

/// Home (board Invoices): + for a new invoice, search in the bar (pulled down from under the title, as in Mail), the
/// summary card (Collected's glance, then Outstanding, Overdue and Drafts), the status chips and the invoices, newest
/// first. Tap one for its screen, or Collected for the full chart.
struct InvoicesView: View {
    @Query private var invoices: [Invoice]
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    /// Nil in previews; set at the root, where setup's "Create my first invoice" asks for a new invoice.
    @Environment(AppNavigation.self) private var navigation: AppNavigation?
    @State private var editing: InvoiceEditorTarget?
    /// Past the free plan's cap: the Premium screen's limit version instead of the editor.
    @State private var showingLimit = false
    @State private var filter = InvoiceFilter.all
    @State private var search = ""
    /// Read again when the app comes back and when the day changes, so Overdue, "edited today" and the chart's
    /// current month move on while the app stays open.
    @State private var today = Date.now
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        NavigationStack {
            Group {
                if invoices.isEmpty {
                    ContentUnavailableView {
                        Label("No invoices yet", systemImage: "doc.text")
                    } description: {
                        Text("Tap + to make your first invoice.")
                    }
                } else {
                    list
                }
            }
            .screenTitle("Invoices", plusLabel: "New invoice", showsPlus: profiles.current != nil) {
                startNewInvoice()
            }
            .yourBusinessDestination(profiles.current, context: context)
            .navigationDestination(for: Invoice.self) { invoice in
                if let settings = profiles.current {
                    InvoiceDetailView(invoice: invoice, settings: settings, context: context)
                }
            }
            .navigationDestination(for: CollectedRoute.self) { _ in
                if let collected {
                    CollectedView(card: collected)
                }
            }
        }
        .task {
            if navigation?.takeNewInvoiceRequest() == true, profiles.current != nil {
                startNewInvoice()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                today = .now
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = .now
        }
        .premiumLimitSheet(isPresented: $showingLimit)
        .sheet(item: $editing) { target in
            if let settings = profiles.current {
                InvoiceEditorView(target: target, context: context, settings: settings)
            }
        }
    }

    /// + and setup's "Create my first invoice": the editor, or past the free plan's cap (after a reinstall, the
    /// Keychain or iCloud still remembers this month's) the Premium screen's limit version. Setup has finished by
    /// then, so the Premium screen is never part of setup.
    private func startNewInvoice() {
        if FreeInvoiceCounter.shared.allowsNewInvoice(in: context) {
            editing = .new
        } else {
            showingLimit = true
        }
    }

    /// What came in each month, in the business's currency: home's glance and the Collected screen.
    private var collected: CollectedCard? {
        profiles.current.flatMap { profile in
            CollectedCard(invoices: invoices, currencyCode: profile.currencyCode, today: today, calendar: .current)
        }
    }

    private var list: some View {
        let list = InvoiceList(invoices: invoices, filter: filter, search: search, today: today, calendar: .current)
        return List {
            TilesCard(
                tiles: list.tiles(yourCurrency: profiles.current.flatMap { Currency(code: $0.currencyCode) }),
                collected: collected,
            )
            .cardListRow(top: 4, bottom: 6)
            FilterChips(selection: $filter)
                .cardListRow(top: 6, bottom: 4)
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
                NavigationLink(value: row.invoice) {
                    InvoiceRow(row: row)
                }
                .navigationLinkIndicatorVisibility(.hidden)
                .cardListRow()
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .readableListMargins()
        .scrollDismissesKeyboard(.interactively)
        .searchable(text: $search, placement: .navigationBarDrawer, prompt: "Search client or number")
        // Names and invoice numbers: nothing to correct or capitalise.
        .autocorrectionDisabled()
        .textInputAutocapitalization(.never)
    }
}

/// The summary card (board Invoices): Collected's glance, which opens the Collected screen, then Outstanding, Overdue
/// (in the Overdue colour) and Drafts.
private struct TilesCard: View {
    let tiles: InvoiceList.Tiles
    let collected: CollectedCard?

    var body: some View {
        Card(cornerRadius: 22) {
            VStack(alignment: .leading, spacing: 12) {
                if let collected {
                    NavigationLink(value: CollectedRoute()) {
                        CollectedGlance(card: collected)
                    }
                    .buttonStyle(.plain)
                    .navigationLinkIndicatorVisibility(.hidden)
                }
                HStack(alignment: .top, spacing: 8) {
                    tile("Outstanding", tiles.outstanding, color: .primary)
                    tile(
                        "Overdue",
                        tiles.overdue,
                        color: tiles.hasOverdue ? StatusStyle.color(for: .overdue) : .primary,
                    )
                    tile("Drafts", tiles.drafts, color: .primary)
                }
            }
            .padding(Theme.rowPadding)
        }
    }

    private func tile(_ label: LocalizedStringKey, _ value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(Theme.secondaryText)
            Text(verbatim: value)
                .font(.body.weight(.semibold))
                .fontDesign(.rounded)
                .monospacedDigit()
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

/// All, Draft, Unpaid, Paid: the chosen one filled in the text colour, the rest as white cards.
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
                        .background(isOn ? Color.primary : Theme.card, in: .capsule)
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
    /// What an empty filter says when nothing is being searched, under the tiles and chips (``EmptyStateCard``).
    var emptyTitle: LocalizedStringKey {
        switch self {
        case .all: "No invoices yet"
        case .draft: "No drafts"
        case .unpaid: "Nothing unpaid"
        case .paid: "No paid invoices yet"
        }
    }

    /// The line under it: what the filter would show.
    var emptyMessage: LocalizedStringKey {
        switch self {
        case .all: "Tap + to make your first invoice."
        case .draft: "Invoices you haven't sent yet show here."
        case .unpaid: "Sent invoices waiting to be paid show here."
        case .paid: "Invoices you mark paid show here."
        }
    }

    var title: LocalizedStringKey {
        switch self {
        case .all: "All"
        case .draft: "Draft"
        case .unpaid: "Unpaid"
        case .paid: "Paid"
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
