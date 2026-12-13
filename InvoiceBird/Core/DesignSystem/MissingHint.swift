import SwiftUI

/// The one grey line under a disabled button saying what's missing, e.g. "Add the rate for GST free."
struct MissingHint: View {
    let text: LocalizedStringKey

    var body: some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
    }
}
