import SwiftData
import SwiftUI

/// The sheets opened from an invoice or client screen: editors, the paid date, the full PDF and sending. Folding the
/// Duo swaps the split for a stack, which would close a sheet and lose its input, so Invoices and Clients present them
/// above the swap (``SwiftUICore/View/detailSheets(_:settings:onDeleteClient:)``).
@MainActor @Observable
final class DetailSheets {
    var invoiceEditor: InvoiceEditorTarget?
    /// The client being edited from its own screen.
    var clientEditor: Client?
    /// Mark Paid's date sheet, with the date picked so far.
    var markingPaid: MarkPaidRequest?
    /// The full PDF, from tapping the preview page.
    var viewingPDF: PDFViewerRequest?
    /// Send Invoice, Send Another Way… or Share PDF, for ``InvoiceSendFlow`` to start.
    var sending: SendRequest?

    /// Starts sending or sharing `invoice` as `request` says, with its PDF as it is now.
    func send(_ request: InvoiceSendFlow.Request, invoice: Invoice, settings: BusinessProfile, pdf: RenderedPDF?) {
        sending = SendRequest(invoice: invoice, settings: settings, pdf: pdf, request: request)
    }

    /// Opens Mark Paid's date sheet for `invoice`, on `today`.
    func markPaid(_ invoice: Invoice, today: Date = .now) {
        markingPaid = MarkPaidRequest(invoice: invoice, date: today)
    }

    /// Marks the invoice paid on the date picked and saves, closing the sheet.
    func confirmMarkPaid(in context: ModelContext) throws {
        guard let request = markingPaid else { return }
        markingPaid = nil
        try request.invoice.markPaid(on: request.date)
        try context.save()
    }
}

/// Mark Paid's date sheet: the invoice and the date picked, kept here so folding the iPhone Duo doesn't lose it.
struct MarkPaidRequest: Identifiable {
    let id = UUID()
    let invoice: Invoice
    var date: Date
}

/// Sending or sharing one invoice: what ``InvoiceSendFlow`` needs, and how to send.
struct SendRequest: Identifiable {
    let id = UUID()
    let invoice: Invoice
    let settings: BusinessProfile
    let pdf: RenderedPDF?
    let request: InvoiceSendFlow.Request
}

/// The full PDF and the invoice's number for its title.
struct PDFViewerRequest: Identifiable {
    let id = UUID()
    let pdf: RenderedPDF
    let title: String
}

extension View {
    /// Presents `sheets` here and hands them to the screens below. `onDeleteClient` runs after the client sheet closes
    /// on delete, so the client's screen closes first.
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
    /// Mark Paid or a sending step couldn't save.
    @State private var saveFailed = false
    @Environment(\.horizontalSizeClass) private var sizeClass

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
            .sheet(item: $sheets.markingPaid) { request in
                MarkPaidSheet(sentAt: request.invoice.sentAt, date: paidDate(otherwise: request.date)) {
                    do {
                        try sheets.confirmMarkPaid(in: context)
                    } catch {
                        saveFailed = true
                    }
                }
                .tint(Theme.accent)
            }
            .sheet(item: $sheets.viewingPDF) { request in
                PDFViewerSheet(pdf: request.pdf, title: request.title)
                    .tint(Theme.accent)
            }
            .modifier(InvoiceSendFlow(request: $sheets.sending, failed: $saveFailed))
            .saveFailedAlert(isPresented: $saveFailed)
            // Folding the Duo: an alert kept open across it shows but its buttons do nothing, so close it. Sheets carry
            // on.
            .onChange(of: sizeClass) { saveFailed = false }
    }

    /// The date picked in Mark Paid's sheet; `otherwise` while the sheet closes.
    private func paidDate(otherwise date: Date) -> Binding<Date> {
        Binding {
            sheets.markingPaid?.date ?? date
        } set: {
            sheets.markingPaid?.date = $0
        }
    }

    private func deleteIfRequested() {
        guard let client = deleting else { return }
        deleting = nil
        onDeleteClient(client)
    }
}
