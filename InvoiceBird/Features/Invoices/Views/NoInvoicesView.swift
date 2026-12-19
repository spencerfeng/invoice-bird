import SwiftUI

/// What Home and Invoices show before the first invoice: "No invoices yet / Tap + to make your first invoice." Both
/// screens have the + it points to.
struct NoInvoicesView: View {
    var body: some View {
        ContentUnavailableView {
            Label("No invoices yet", systemImage: "doc.text")
        } description: {
            Text("Tap + to make your first invoice.")
        }
    }
}
