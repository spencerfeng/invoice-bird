import SwiftUI

/// The system share sheet for a file; reports whether the user completed an action (it can't tell whether an
/// email went out).
struct ShareSheet: UIViewControllerRepresentable {
    let file: URL
    let onFinish: (Bool) -> Void

    func makeUIViewController(context _: Context) -> UIActivityViewController {
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, completed, _, _ in onFinish(completed) }
        return sheet
    }

    func updateUIViewController(_: UIActivityViewController, context _: Context) {}
}
