import SwiftData
import SwiftUI

extension View {
    /// + on Home and Invoices, and setup's "Create my first invoice": setting `isRequested` opens the editor, or past
    /// the free plan's cap (after a reinstall, the Keychain or iCloud still remembers this month's) the Premium
    /// screen's limit version. Setup has finished by then, so the Premium screen is never part of setup.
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
