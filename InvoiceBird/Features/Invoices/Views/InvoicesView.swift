import InvoiceKit
import SwiftData
import SwiftUI

/// Invoices (board Invoices, without its summary card, which is Home since 2026-12-20): + for a new invoice, search
/// in the bar (pulled down from under the title, as in Mail), the status chips and the invoices, newest first. Tap one
/// for its screen. Home's tiles open it on a chip.
struct InvoicesView: View {
    @Query private var invoices: [Invoice]
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    /// Nil in previews; set at the root, where Home's tiles ask for a chip.
    @Environment(AppNavigation.self) private var navigation: AppNavigation?
    @State private var path = NavigationPath()
    @State private var creatingInvoice = false
    @State private var filter = InvoiceFilter.all
    @State private var search = ""
    @State private var searching = false
    /// Kept current, so Overdue and "edited today" move on while the app stays open.
    @State private var today = Date.now

    var body: some View {
        NavigationStack(path: $path) {
            Group {
                if invoices.isEmpty {
                    NoInvoicesView()
                } else {
                    list
                }
            }
            .screenTitle("Invoices", plusLabel: "New invoice", showsPlus: profiles.current != nil) {
                creatingInvoice = true
            }
            .yourBusinessDestination(profiles.current, context: context)
            .navigationDestination(for: Invoice.self) { invoice in
                if let settings = profiles.current {
                    InvoiceDetailView(invoice: invoice, settings: settings, context: context)
                }
            }
        }
        // A Home tile: back to the list, on its chip, with the search closed.
        .onChange(of: navigation?.requestedInvoiceFilter, initial: true) {
            guard let chip = navigation?.takeInvoiceFilterRequest() else { return }
            filter = chip
            search = ""
            searching = false
            path = NavigationPath()
        }
        .keepsCurrentDay($today)
        .newInvoiceFlow(isRequested: $creatingInvoice)
    }

    private var list: some View {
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
        case .unpaid: "Sent invoices waiting to be paid show here."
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
