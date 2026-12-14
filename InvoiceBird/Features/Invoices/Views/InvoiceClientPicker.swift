import SwiftData
import SwiftUI

/// Bill to's client picker: the active clients (archived ones never appear), searchable, with New client at the
/// top so a client can be added without leaving the invoice.
struct InvoiceClientPicker: View {
    @Binding var selection: Client?
    let businessCountry: String

    @Query(Client.active) private var clients: [Client]
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var addingClient = false

    var body: some View {
        NavigationStack {
            List {
                Button { addingClient = true } label: {
                    Card {
                        CardRow {
                            Label("New client", systemImage: "plus")
                                .fontWeight(.semibold)
                                .foregroundStyle(Theme.accent)
                            Spacer()
                        }
                    }
                }
                .buttonStyle(.plain)
                .cardListRow()
                ForEach(ClientList(clients: clients, today: .now, calendar: .current, search: search).rows) { row in
                    Button {
                        selection = row.client
                        dismiss()
                    } label: {
                        Card {
                            HStack(spacing: Theme.rowSpacing) {
                                InitialsTile(row.initials, size: 38)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: row.name).font(.subheadline.weight(.semibold))
                                    if let email = row.email {
                                        Text(verbatim: email).font(.footnote).foregroundStyle(Theme.secondaryText)
                                    }
                                }
                                Spacer()
                                if row.client === selection {
                                    Image(systemName: "checkmark")
                                        .font(.subheadline.bold())
                                        .foregroundStyle(Theme.accent)
                                        .accessibilityHidden(true)
                                }
                            }
                            .padding(.vertical, 10)
                            .padding(.horizontal, Theme.rowPadding)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .cardListRow()
                    .accessibilityAddTraits(row.client === selection ? .isSelected : [])
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Theme.background)
            .searchable(
                text: $search,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text("Search name or email"),
            )
            .navigationTitle("Bill to")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "xmark", role: .cancel) { dismiss() }
                        .tint(.primary)
                }
            }
        }
        .sheet(isPresented: $addingClient) {
            ClientEditView(target: .new, context: context, businessCountry: businessCountry) { client in
                selection = client
                dismiss()
            }
        }
    }
}

#if DEBUG
    #Preview("Bill to") {
        InvoiceClientPicker(selection: .constant(nil), businessCountry: "AU")
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Bill to, dark") {
        InvoiceClientPicker(selection: .constant(nil), businessCountry: "AU")
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }
#endif
