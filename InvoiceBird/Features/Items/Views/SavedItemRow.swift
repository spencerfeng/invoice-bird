import SwiftUI

/// A saved item in Settings › Items: name over a line of description, price on the right with its tax under it. At
/// accessibility sizes the price goes below.
struct SavedItemRow: View {
    let title: String
    let detail: String?
    let price: String
    let tax: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            switch ListRowLayout(typeSize) {
            case .beside:
                HStack(alignment: .firstTextBaseline, spacing: Theme.rowSpacing) {
                    words.lineLimit(1)
                    Spacer(minLength: 8)
                    amount(alignment: .trailing)
                        .lineLimit(1)
                        .layoutPriority(1)
                }
            case .stacked:
                VStack(alignment: .leading, spacing: 6) {
                    words.lineLimit(3)
                    amount(alignment: .leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, Theme.rowPadding)
        .frame(minHeight: 46)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title)
                .font(.subheadline.weight(.semibold))
            if let detail {
                Text(verbatim: detail)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
    }

    private func amount(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(verbatim: price)
                .font(.subheadline.weight(.semibold))
                .fontDesign(.rounded)
                .monospacedDigit()
            Text(verbatim: tax)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}
