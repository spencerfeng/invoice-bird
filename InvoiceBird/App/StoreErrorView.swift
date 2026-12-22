import SwiftUI

/// Shown instead of the app when the store can't open. Nothing is deleted; the details help a bug report.
struct StoreErrorView: View {
    let reason: String

    var body: some View {
        // Centred when it fits; at the largest text sizes it's twice the screen's height, so it scrolls.
        ViewThatFits(in: .vertical) {
            message
            ScrollView { message }
        }
    }

    private var message: some View {
        ContentUnavailableView {
            Label("Can't Open Your Invoices", systemImage: "exclamationmark.triangle")
        } description: {
            // One localized sentence; splitting it would break translation.
            Text(
                "Invoice Bird couldn't open its storage on this iPhone. Nothing has been deleted. Close the app and open it again; if this keeps happening, restart your iPhone. If it still happens, contact support." // swiftlint:disable:this line_length
            )
        } actions: {
            Link("Contact Support", destination: Website.support)
                .fontWeight(.semibold)
                .padding(.bottom, 8)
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
