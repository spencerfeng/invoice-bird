import SwiftData
import SwiftUI

/// Sending and sharing (DESIGN.md › Send). `SendInvoiceModel` decides each step; this presents one at a time, the next
/// only after the last closes, so SwiftUI never drops a sheet or the did-you-send question. Run by Invoices and Clients
/// (``DetailSheets``) above the Duo's switch, so folding doesn't close it.
struct InvoiceSendFlow: ViewModifier {
    enum Request {
        case send, share
    }

    /// A new request starts the flow; it's taken at once.
    @Binding var request: SendRequest?
    /// Set when saving the result fails.
    @Binding var failed: Bool

    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// The invoice being sent, its business and its PDF, from the request that started the flow.
    @State private var current: SendRequest?
    @State private var send: SendInvoiceModel?
    @State private var presented: Presented?
    /// What opens once the current sheet has closed.
    @State private var next: Presented?
    /// The did-you-send question waits for a share sheet that is still open to close.
    @State private var asksOnClose = false
    /// The share sheet on screen, until its closing has finished; a late result can't then close a newer sheet.
    @State private var openShare: UUID?
    @State private var askingDidSend = false
    @State private var mailFailed = false

    func body(content: Content) -> some View {
        content
            .onChange(of: request?.id) {
                guard let newValue = request else { return }
                request = nil
                current = newValue
                send = nil
                switch newValue.request {
                case .send: open(sendModel().firstStep())
                case .share: shareFile(asSending: false).map { presented = $0 }
                }
            }
            .sheet(item: $presented, onDismiss: showNext) { sheet in
                switch sheet {
                case .choose: chooseSheet
                case .mail: mailSheet
                case let .share(file): ShareSheet(file: file.url, email: file.isSending ? email : nil) { completed in
                        switch ShareFinish(sending: file.isSending, completed: completed, sheet: whereIs(file)) {
                        case .closeThenAsk:
                            asksOnClose = true
                            presented = nil
                        case .close: presented = nil
                        case .askNow: askingDidSend = true
                        case .nothing: break
                        }
                    }
                    .presentationDetents([.medium, .large])
                    .onAppear { openShare = file.id }
                }
            }
            .alert(
                Text("Did you send \(current?.invoice.number ?? "")?"),
                isPresented: $askingDidSend,
            ) {
                Button("Yes, Mark as Sent") { answerDidSend(true) }
                Button("Not Yet", role: .cancel) {}
            } message: {
                Text("""
                The other app doesn't tell us whether the email went out.
                """)
            }
            .alert("Couldn't Send", isPresented: $mailFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Mail couldn't send it. Try again, or send it with another email app.")
            }
            // Folding the Duo: an alert kept open across it shows but does nothing, so close it. That counts as not yet
            // sent; the ⋯ menu can still mark it.
            .onChange(of: sizeClass) {
                askingDidSend = false
                mailFailed = false
            }
    }

    @ViewBuilder
    private var chooseSheet: some View {
        if let send {
            SendInvoiceSheet(
                model: send,
                pdfSize: pdf?.data.count ?? 0,
                canSendMail: MailComposer.canSendMail,
            ) { method in
                do {
                    try send.rememberChoice()
                } catch {
                    failed = true
                }
                next = present(send.step(for: method))
                presented = nil
            }
            .tint(Theme.accent)
        }
    }

    @ViewBuilder
    private var mailSheet: some View {
        if let send, let pdf {
            MailComposer(
                recipients: send.recipients,
                subject: send.subject,
                body: send.body,
                attachment: pdf.data,
                fileName: send.fileName,
            ) { outcome in
                presented = nil
                do {
                    try send.mailFinished(outcome)
                } catch SendInvoiceModel.SendError.mailFailed {
                    mailFailed = true
                } catch {
                    failed = true
                }
            }
            .ignoresSafeArea()
        }
    }

    private var pdf: RenderedPDF? {
        current?.pdf
    }

    /// The model for the invoice being sent, made once per request. Only called while there is one.
    private func sendModel() -> SendInvoiceModel {
        if let send {
            return send
        }
        guard let current else { preconditionFailure("Sending starts with a request") }
        let made = SendInvoiceModel(
            invoice: current.invoice,
            settings: current.settings,
            context: context,
            canSendMail: MailComposer.canSendMail,
        )
        send = made
        return made
    }

    private func open(_ step: SendInvoiceModel.Step) {
        presented = present(step)
    }

    private func present(_ step: SendInvoiceModel.Step) -> Presented? {
        switch step {
        case .choose: .choose
        case .mail: .mail
        case .share:
            // The PDF and message go to the app; the client's address is copied, for its To field.
            copyForOtherApp()
        }
    }

    private func copyForOtherApp() -> Presented? {
        let model = sendModel()
        UIPasteboard.general.string = model.copiedText
        return shareFile(asSending: true)
    }

    /// The subject and one-line message for the share sheet, read from the send already made (copying the message made
    /// it), so drawing never makes one.
    private var email: (subject: String, body: String)? {
        send.map { ($0.subject, $0.sharedBody) }
    }

    private func shareFile(asSending: Bool) -> Presented? {
        guard let url = pdf?.file else { return nil }
        return .share(SharedFile(url: url, isSending: asSending))
    }

    private func whereIs(_ file: SharedFile) -> ShareFinish.Sheet {
        if openShare == file.id {
            return .open
        }
        return presented == nil ? .closed : .replaced
    }

    private func showNext() {
        openShare = nil
        presented = next
        next = nil
        if asksOnClose {
            asksOnClose = false
            askingDidSend = true
        }
    }

    private func answerDidSend(_ sent: Bool) {
        do {
            try sendModel().answeredDidSend(sent)
        } catch {
            failed = true
        }
    }
}

/// The one sheet the flow shows at a time.
private enum Presented: Identifiable {
    case choose, mail, share(SharedFile)

    var id: String {
        switch self {
        case .choose: "choose"
        case .mail: "mail"
        case let .share(file): "share-\(file.id)"
        }
    }
}

/// A PDF for the share sheet; `isSending` asks whether it was sent afterwards.
private struct SharedFile {
    /// Each showing is its own, as sending and sharing one invoice use the same file.
    let id = UUID()
    let url: URL
    let isSending: Bool
}
