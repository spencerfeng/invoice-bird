import SwiftData
import SwiftUI

extension View {
    /// The + on Home and Invoices, and setup's last screen: `isRequested` opens the editor, or past the free cap
    /// (remembered across reinstalls) the Premium screen's limit version. Setup is finished by then, so Premium is
    /// never part of setup.
    func newInvoiceFlow(isRequested: Binding<Bool>) -> some View {
        modifier(NewInvoiceFlow(isRequested: isRequested))
    }
}

private struct NewInvoiceFlow: ViewModifier {
    @Binding var isRequested: Bool
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    @State private var editing: InvoiceEditorTarget?
    @State private var showingLimit = false

    func body(content: Content) -> some View {
        content
            .onChange(of: isRequested, initial: true) { _, requested in
                guard requested else { return }
                isRequested = false
                if FreeInvoiceCounter.shared.allowsNewInvoice(in: context) {
                    editing = .new
                } else {
                    showingLimit = true
                }
            }
            .premiumLimitSheet(isPresented: $showingLimit)
            .sheet(item: $editing) { target in
                if let settings = profiles.current {
                    InvoiceEditorView(target: target, context: context, settings: settings)
                }
            }
    }
}
