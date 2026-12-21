import InvoiceKit
import SwiftData
import SwiftUI

/// A client's screen (DESIGN.md, Clients): who they are, what they owe, New Invoice for This Client, and their
/// invoices, newest first. Edit opens the client sheet. Whoever pushes it declares the `Invoice` destination its
/// invoice rows link to, on the same navigation stack.
struct ClientDetailView: View {
    let client: Client
    let settings: BusinessProfile?
    /// Deleting the client, asked for in Edit: called once the sheet has closed, so whoever pushed this screen can
    /// close it before the client goes.
    var onDelete: (Client) -> Void = { _ in }

    @Environment(\.modelContext) private var context
    @State private var editingClient = false
    @State private var deleteRequested = false
    @State private var editingInvoice: InvoiceEditorTarget?
    /// Clients presents the editors, so folding the iPhone Duo doesn't close them; nil in previews, where this screen
    /// presents them.
    @Environment(DetailSheets.self) private var sheets: DetailSheets?
    /// Past the free plan's cap: the Premium screen's limit version instead of the editor.
    @State private var showingLimit = false

    var body: some View {
        let row = ClientList(clients: [client], today: .now, calendar: .current, search: "").rows.first
        let invoices = InvoiceList(
            invoices: client.invoices ?? [],
            filter: .all,
            search: "",
            today: .now,
            calendar: .current,
        )
        List {
            if let row {
                ClientRow(row: row, yourCurrency: settings.flatMap { Currency(code: $0.currencyCode) })
                    .cardListRow(top: 4, bottom: 8)
            }
            if !client.isArchived, settings != nil {
                MainActionButton(title: "New Invoice for This Client") {
                    if FreeInvoiceCounter.shared.allowsNewInvoice(in: context) {
                        if let sheets {
                            sheets.invoiceEditor = .newFor(client)
                        } else {
                            editingInvoice = .newFor(client)
                        }
                    } else {
                        showingLimit = true
                    }
                }
                .cardListRow(top: 4, bottom: 12)
            }
            Section {
                ForEach(invoices.rows) { invoiceRow in
                    NavigationLink(value: invoiceRow.invoice) {
                        InvoiceRow(row: invoiceRow)
                    }
                    .navigationLinkIndicatorVisibility(.hidden)
                    .cardListRow()
                }
                if invoices.rows.isEmpty {
                    EmptyStateCard(title: "No invoices yet", message: "Invoices for \(client.name) will show here.")
                        .cardListRow()
                }
            } header: {
                SectionCaption(text: String(localized: "Invoices"))
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 0, trailing: 16))
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .readableListMargins()
        .background(Theme.background)
        .navigationTitle(client.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") {
                    if let sheets {
                        sheets.clientEditor = client
                    } else {
                        editingClient = true
                    }
                }
                .barButtonColour()
            }
        }
        .sheet(isPresented: $editingClient, onDismiss: deleteIfRequested) {
            ClientEditView(
                target: .edit(client),
                context: context,
                businessCountry: settings?.countryCode ?? "",
                onSaved: { _ in },
                onDelete: { deleteRequested = true },
            )
        }
        .premiumLimitSheet(isPresented: $showingLimit)
        .sheet(item: $editingInvoice) { target in
            if let settings {
                InvoiceEditorView(target: target, context: context, settings: settings)
            }
        }
    }

    private func deleteIfRequested() {
        guard deleteRequested else { return }
        deleteRequested = false
        onDelete(client)
    }
}

#if DEBUG
    @MainActor private func previewClient(named name: String = "Harbor & Pine") -> some View {
        let context = AppModelContainer.preview.mainContext
        let client = (try? context.fetch(Client.active).first { $0.name == name }) ?? {
            let new = Client(name: name)
            context.insert(new)
            return new
        }()
        let settings = try? BusinessProfile.current(in: context)
        return NavigationStack {
            ClientDetailView(client: client, settings: settings)
                .yourBusinessDestination(settings, context: context)
                .navigationDestination(for: Invoice.self) { invoice in
                    if let settings {
                        InvoiceDetailView(invoice: invoice, settings: settings, context: context)
                    }
                }
        }
        .modelContainer(AppModelContainer.preview)
    }

    #Preview("Client") {
        previewClient()
    }

    #Preview("Client, dark") {
        previewClient()
            .preferredColorScheme(.dark)
    }

    #Preview("Client, iPhone Duo unfolded", traits: .duoUnfolded) {
        previewClient()
            .duoUnfoldedSizeClasses()
    }

    #Preview("Client, no invoices") {
        previewClient(named: "Fernleaf Studio")
    }

    #Preview("Client, no invoices, dark") {
        previewClient(named: "Fernleaf Studio")
            .preferredColorScheme(.dark)
    }
#endif
