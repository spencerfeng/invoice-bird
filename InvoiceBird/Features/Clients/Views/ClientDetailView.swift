import InvoiceKit
import SwiftData
import SwiftUI

/// A client's screen (DESIGN.md, Clients): who they are, what they owe, New invoice for this client, and their
/// invoices, newest first. Edit opens the client sheet.
struct ClientDetailView: View {
    let client: Client
    let settings: BusinessProfile?

    @Environment(\.modelContext) private var context
    @State private var editingClient = false
    @State private var editingInvoice: InvoiceEditorTarget?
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
                MainActionButton(title: "New invoice for this client") {
                    if FreeInvoiceCounter.shared.allowsNewInvoice(in: context) {
                        editingInvoice = .newFor(client)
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
                    Footnote(text: String(localized: "No invoices for this client yet."))
                        .cardListRow()
                }
            } header: {
                SectionCaption(text: String(localized: "Invoices"))
                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 0, trailing: 16))
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .navigationTitle(client.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { editingClient = true }
            }
        }
        .navigationDestination(for: Invoice.self) { invoice in
            if let settings {
                InvoiceDetailView(invoice: invoice, settings: settings, context: context)
            }
        }
        .sheet(isPresented: $editingClient) {
            ClientEditView(target: .edit(client), context: context, businessCountry: settings?.countryCode ?? "")
        }
        .premiumLimitSheet(isPresented: $showingLimit)
        .sheet(item: $editingInvoice) { target in
            if let settings {
                InvoiceEditorView(target: target, context: context, settings: settings)
            }
        }
    }
}

#if DEBUG
    @MainActor private func previewClient() -> some View {
        let context = AppModelContainer.preview.mainContext
        let client = (try? context.fetch(Client.active).first { $0.name == "Harbor & Pine" }) ?? Client(name: "Preview")
        return NavigationStack {
            ClientDetailView(client: client, settings: try? BusinessProfile.current(in: context))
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
#endif
