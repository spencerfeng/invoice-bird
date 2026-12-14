import InvoiceKit
import SwiftData
import SwiftUI

/// Home: the invoices. + starts a new invoice (once the free-plan check allows it). Until phase 8 brings the real
/// list (board Invoices: filters, status bars, summary tiles), invoices show in a simple temporary list, newest
/// first; tap one to edit it.
struct InvoicesView: View {
    @Query(sort: \Invoice.createdAt, order: .reverse) private var invoices: [Invoice]
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    /// Nil in previews; set at the root, where setup's "Create my first invoice" asks for a new invoice.
    @Environment(AppNavigation.self) private var navigation: AppNavigation?
    @State private var editing: InvoiceEditorTarget?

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
                    List(invoices) { invoice in
                        // Only drafts can be edited: a sent invoice's details are frozen (phase 8 adds its detail).
                        let isDraft = invoice.status(today: .now, calendar: .current) == .draft
                        Button { editing = .edit(invoice) } label: {
                            TemporaryInvoiceRow(invoice: invoice)
                        }
                        .buttonStyle(.plain)
                        .disabled(!isDraft)
                        .cardListRow()
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .screenTitle("Invoices") {
                if profiles.first != nil {
                    AddButton(title: "New invoice") {
                        if FreeLimit.allowsNewInvoice(in: context) {
                            editing = .new
                        }
                    }
                }
            }
        }
        .task {
            if navigation?.takeNewInvoiceRequest() == true, profiles.first != nil {
                editing = .new
            }
        }
        .sheet(item: $editing) { target in
            if let settings = profiles.first {
                InvoiceEditorView(target: target, context: context, settings: settings)
            }
        }
    }
}

/// Phase 7's stand-in row: number, client and total. Phase 8 replaces it with the board's row.
private struct TemporaryInvoiceRow: View {
    let invoice: Invoice

    private var status: String {
        StatusStyle.title(for: invoice.status(today: .now, calendar: .current))
    }

    var body: some View {
        Card {
            HStack(spacing: Theme.rowSpacing) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: invoice.client?.name ?? String(localized: "No client"))
                        .font(.subheadline.weight(.semibold))
                    Text("\(invoice.number) · \(status)", comment: "A temporary invoice row: its number and status")
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Text(verbatim: (try? invoice.totals().total.text()) ?? "")
                    .font(.subheadline.weight(.semibold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
            }
            .padding(.vertical, 10)
            .padding(.horizontal, Theme.rowPadding)
        }
        .accessibilityElement(children: .combine)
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
#endif
