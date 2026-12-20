import SwiftData
import SwiftUI

/// The editors opened from an invoice's or a client's screen (Edit, Duplicate, New invoice for this client). On the
/// iPhone Duo, folding or unfolding swaps the list beside its detail for the phone's stack, which removes the screen
/// the editor was opened from and would close the editor, losing what was typed. Invoices and Clients present them
/// instead (``SwiftUICore/View/detailSheets(_:settings:onDeleteClient:)``), above that swap, so they stay open.
@MainActor @Observable
final class DetailSheets {
    var invoiceEditor: InvoiceEditorTarget?
    /// The client being edited from its own screen.
    var clientEditor: Client?
}

extension View {
    /// Presents `sheets`' editors here and hands `sheets` to the screens below. `onDeleteClient` runs once the client
    /// sheet has closed after Delete, so the client's screen can close before the client goes.
    func detailSheets(
        _ sheets: DetailSheets,
        settings: BusinessProfile?,
        onDeleteClient: @escaping (Client) -> Void = { _ in },
    ) -> some View {
        modifier(DetailSheetsModifier(sheets: sheets, settings: settings, onDeleteClient: onDeleteClient))
    }
}

private struct DetailSheetsModifier: ViewModifier {
    @Bindable var sheets: DetailSheets
    let settings: BusinessProfile?
    let onDeleteClient: (Client) -> Void
    @Environment(\.modelContext) private var context
    @State private var deleting: Client?

    func body(content: Content) -> some View {
        content
            .environment(sheets)
            .sheet(item: $sheets.invoiceEditor) { target in
                if let settings {
                    InvoiceEditorView(target: target, context: context, settings: settings)
                        .tint(Theme.accent)
                }
            }
            .sheet(item: $sheets.clientEditor, onDismiss: deleteIfRequested) { client in
                ClientEditView(
                    target: .edit(client),
                    context: context,
                    businessCountry: settings?.countryCode ?? "",
                    onSaved: { _ in },
                    onDelete: { deleting = client },
                )
            }
    }

    private func deleteIfRequested() {
        guard let client = deleting else { return }
        deleting = nil
        onDeleteClient(client)
    }
}
