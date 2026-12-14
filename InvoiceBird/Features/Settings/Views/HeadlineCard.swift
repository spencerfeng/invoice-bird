import SwiftUI

/// The big value at the top of a settings sheet: a caption, the value large, and an optional line under it
/// (Edit rate's "GST · 10% · On $100.00: $10.00 tax"; Number format's next invoice).
struct HeadlineCard: View {
    let caption: String
    let value: String
    var detail: String?
    var valueSize: CGFloat = 40

    var body: some View {
        Card {
            VStack(spacing: 4) {
                Text(verbatim: caption.isEmpty ? " " : caption)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                Text(verbatim: value)
                    .font(.system(size: valueSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                if let detail {
                    Text(verbatim: detail)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
        }
        .accessibilityElement(children: .combine)
    }
}
