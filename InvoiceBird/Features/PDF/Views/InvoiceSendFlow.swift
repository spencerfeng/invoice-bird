import SwiftData
import SwiftUI

/// Send invoice, Send another way… and Share PDF for one invoice (DESIGN.md › Send). `SendInvoiceModel`
/// decides each step; this presents them one at a time, opening the next only once the last has closed, so
/// SwiftUI never drops a sheet or the "Did you send it?" question.
struct InvoiceSendFlow: ViewModifier {
    enum Request {
        case send, sendAnotherWay, share
    }

    let invoice: Invoice
    let settings: BusinessProfile
    let pdf: RenderedPDF?
    @Binding var request: Request?
    /// Set when saving the result fails.
    @Binding var failed: Bool

    @Environment(\.modelContext) private var context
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
            .onChange(of: request) { _, newValue in
                guard let newValue else { return }
                request = nil
                switch newValue {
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
            .alert(Text("Did you send \(invoice.number)?"), isPresented: $askingDidSend) {
                Button("Yes, mark as sent") { answerDidSend(true) }
                Button("Not yet", role: .cancel) {}
            } message: {
                Text("""
                The other app doesn't tell us whether the email went out. \
                The subject and message were also copied, in case the app didn't add them.
                """)
            }
            .alert("Couldn't send", isPresented: $mailFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Mail couldn't send the email. Please try again.")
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

    private func sendModel() -> SendInvoiceModel {
        if let send {
            return send
        }
        let made = SendInvoiceModel(
            invoice: invoice,
            settings: settings,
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
            // The message goes with the PDF, which mail apps like Gmail put in the email; it's also copied, for
            // apps that don't.
            copyMessage()
        }
    }

    private func copyMessage() -> Presented? {
        let model = sendModel()
        UIPasteboard.general.string = "\(model.subject)\n\n\(model.body)"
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
