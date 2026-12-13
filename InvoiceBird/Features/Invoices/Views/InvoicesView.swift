import SwiftUI

/// Home: the invoice list. Phase 8 fills it. The + for a new invoice arrives with the editor in phase 7; until
/// then it is left out, so no button does nothing.
struct InvoicesView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView {
                Label("No invoices yet", systemImage: "doc.text")
            } description: {
                Text("Your invoices will appear here.")
            }
            .screenTitle("Invoices")
        }
    }
}

#Preview("Invoices, empty") {
    InvoicesView()
}

#Preview("Invoices, empty, dark") {
    InvoicesView()
        .preferredColorScheme(.dark)
}
