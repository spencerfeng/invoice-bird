import InvoiceKit
import SwiftUI

/// A client card in the Clients and Archived lists: tap to edit, swipe left for the client's action. Delete and
/// Archive are confirmed in a dialog attached to this row, so it opens next to the client that was swiped.
struct ClientListRow: View {
    let row: ClientList.Row
    let yourCurrency: Currency?
    /// Open beside the list on the iPhone Duo's inner screen.
    var isSelected = false
    let onTap: () -> Void
    /// Does the client's action once it's confirmed (or straight away for Unarchive).
    let perform: (Client.ListAction) throws -> Void

    @State private var confirming: ClientActionRequest?
    @State private var saveFailed = false

    var body: some View {
        let action = row.client.listAction
        Button(action: onTap) {
            ClientRow(row: row, yourCurrency: yourCurrency)
                .selectedCard(isSelected)
        }
        .buttonStyle(.plain)
        .confirmClientAction($confirming)
        .saveFailedAlert(isPresented: $saveFailed)
        .cardListRow()
        .swipeActions(edge: .trailing, allowsFullSwipe: !action.needsConfirmation) {
            // Red by tint, not the destructive role: that role removes the row at once, and it would snap back if
            // the user cancels the confirmation.
            Button { swiped(action) } label: {
                Label { Text(verbatim: action.shortTitle) } icon: { Image(systemName: action.systemImage) }
            }
            .tint(action.needsConfirmation ? Theme.danger : Theme.accent)
        }
    }

    private func swiped(_ action: Client.ListAction) {
        if action.needsConfirmation {
            confirming = ClientActionRequest(client: row.client, perform: perform)
        } else {
            do {
                try perform(action)
            } catch {
                saveFailed = true
            }
        }
    }
}
