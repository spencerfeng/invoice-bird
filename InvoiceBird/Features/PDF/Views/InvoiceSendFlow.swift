import SwiftData
import SwiftUI

/// Send invoice, Send another way… and Share PDF (DESIGN.md › Send). `SendInvoiceModel` decides each step; this
/// presents them one at a time, opening the next only once the last has closed, so SwiftUI never drops a sheet or
/// the "Did you send it?" question. Invoices and Clients run it (``DetailSheets``), above the iPhone Duo's switch
/// between the list beside its detail and the phone's stack, so folding or unfolding doesn't close it.
struct InvoiceSendFlow: ViewModifier {
    enum Request {
        case send, sendAnotherWay, share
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
    /// "Did you send it?" is asked once the share sheet has closed.
    @State private var asksOnClose = false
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
                case .send: open(sendModel().firstStep(askingAgain: false))
                case .sendAnotherWay: open(sendModel().firstStep(askingAgain: true))
                case .share: shareFile(asSending: false).map { presented = $0 }
                }
            }
            .sheet(item: $presented, onDismiss: showNext) { sheet in
                switch sheet {
                case .choose: chooseSheet
                case .mail: mailSheet
                case let .share(file): ShareSheet(file: file.url, email: file.isSending ? email : nil) { completed in
                        asksOnClose = file.isSending && completed
                        presented = nil
                    }
                    .presentationDetents([.medium, .large])
                }
            }
            .alert(
                Text("Did you send \(current?.invoice.number ?? "")?"),
                isPresented: $askingDidSend,
            ) {
                Button("Yes, mark as sent") { answerDidSend(true) }
                Button("Not yet", role: .cancel) {}
            } message: {
                Text("""
                The other app doesn't tell us whether the email went out.
                """)
            }
            .alert("Couldn't send", isPresented: $mailFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Mail couldn't send the email. Please try again.")
            }
            // Folding or unfolding the iPhone Duo: an alert kept open across the switch stays on screen but its buttons
            // do nothing, so it closes. "Did you send it?" then counts as Not yet; the invoice can still be marked
            // sent from its ⋯.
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

    /// The email's subject and its one-line message, for the share sheet when sending. Read from the model the send
    /// already made (copying the message made it), so drawing the sheet never makes one.
    private var email: (subject: String, body: String)? {
        send.map { ($0.subject, $0.sharedBody) }
    }

    private func shareFile(asSending: Bool) -> Presented? {
        guard let url = pdf?.file else { return nil }
        return .share(SharedFile(url: url, isSending: asSending))
    }

    private func showNext() {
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
        case let .share(file): "share-\(file.url.path())"
        }
    }
}

/// A PDF handed to the share sheet; `isSending` asks "Did you send it?" afterwards.
private struct SharedFile {
    let url: URL
    let isSending: Bool
}
