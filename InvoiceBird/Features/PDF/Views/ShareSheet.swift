import SwiftUI

/// The system share sheet for a file; reports whether the user completed an action (it can't tell whether an
/// email went out). When sending, the email's message goes with the file, so mail apps that take shared text
/// (Gmail, Outlook) start the email with it, and its subject for the ones that ask for one.
struct ShareSheet: UIViewControllerRepresentable {
    let file: URL
    /// The email's subject and message when sending; nil when only sharing the PDF.
    var email: (subject: String, body: String)?
    let onFinish: (Bool) -> Void

    func makeUIViewController(context _: Context) -> UIActivityViewController {
        var items: [Any] = [file]
        if let email {
            items.append(EmailMessage(subject: email.subject, body: email.body))
        }
        let sheet = UIActivityViewController(activityItems: items, applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, completed, _, _ in onFinish(completed) }
        return sheet
    }

    func updateUIViewController(_: UIActivityViewController, context _: Context) {}
}

/// The message as shared text, with the subject offered to apps that ask for one.
private final class EmailMessage: NSObject, UIActivityItemSource {
    let subject: String
    let body: String

    init(subject: String, body: String) {
        self.subject = subject
        self.body = body
    }

    func activityViewControllerPlaceholderItem(_: UIActivityViewController) -> Any {
        body
    }

    /// For apps that write messages; nil for those that would keep it as a stray file or note beside the PDF, or, for
    /// Copy, replace what was copied for the app (the client's address, or the subject and message).
    func activityViewController(
        _: UIActivityViewController,
        itemForActivityType type: UIActivity.ActivityType?,
    ) -> Any? {
        guard let type, Self.fileOnly.contains(type) else { return body }
        return nil
    }

    private static let fileOnly: Set<UIActivity.ActivityType> = [
        .copyToPasteboard,
        .airDrop,
        .print,
        .markupAsPDF,
        .saveToCameraRoll,
        .addToReadingList,
        UIActivity.ActivityType("com.apple.DocumentManagerUICore.SaveToFiles"),
    ]

    func activityViewController(
        _: UIActivityViewController,
        subjectForActivityType _: UIActivity.ActivityType?,
    ) -> String {
        subject
    }
}
