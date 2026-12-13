import SwiftUI

/// Shown instead of the app when the store can't open. Nothing is deleted; the details help a bug report.
struct StoreErrorView: View {
    let reason: String

    var body: some View {
        ContentUnavailableView {
            Label("Can't open your invoices", systemImage: "exclamationmark.triangle")
        } description: {
            // One localized sentence; splitting it would break translation.
            Text(
                "Invoice Bird couldn't open its storage on this iPhone. Nothing has been deleted. Close the app and open it again; if this keeps happening, restart your iPhone." // swiftlint:disable:this line_length
            )
        } actions: {
            Text("Details for a bug report:")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text(verbatim: reason)
                .font(.footnote.monospaced())
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
        }
    }
}

#Preview("Store error") {
    StoreErrorView(reason: "SQLite error 13: database or disk is full")
}
