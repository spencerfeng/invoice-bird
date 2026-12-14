import MessageUI
import SwiftUI

/// Apple Mail's composer inside the app, pre-filled with the PDF attached; reports how it finished.
struct MailComposer: UIViewControllerRepresentable {
    let recipients: [String]
    let subject: String
    let body: String
    let attachment: Data
    let fileName: String
    let onFinish: (SendInvoiceModel.MailOutcome) -> Void

    static var canSendMail: Bool {
        MFMailComposeViewController.canSendMail()
    }

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let composer = MFMailComposeViewController()
        composer.mailComposeDelegate = context.coordinator
        composer.setToRecipients(recipients)
        composer.setSubject(subject)
        composer.setMessageBody(body, isHTML: false)
        composer.addAttachmentData(attachment, mimeType: "application/pdf", fileName: fileName)
        return composer
    }

    func updateUIViewController(_: MFMailComposeViewController, context _: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    /// Mail calls its delegate on the main thread.
    @MainActor
    final class Coordinator: NSObject, @preconcurrency MFMailComposeViewControllerDelegate {
        let onFinish: (SendInvoiceModel.MailOutcome) -> Void

        init(onFinish: @escaping (SendInvoiceModel.MailOutcome) -> Void) {
            self.onFinish = onFinish
        }

        func mailComposeController(
            _: MFMailComposeViewController,
            didFinishWith result: MFMailComposeResult,
            error _: Error?,
        ) {
            let outcome: SendInvoiceModel.MailOutcome = switch result {
            case .sent: .sent
            case .saved: .saved
            case .failed: .failed
            default: .cancelled
            }
            // The caller closes the sheet that holds the composer.
            onFinish(outcome)
        }
    }
}
