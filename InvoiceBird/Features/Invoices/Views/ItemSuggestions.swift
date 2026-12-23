import SwiftUI

/// Saved items matching the name being typed, under its field: tap one to fill in the sheet. Only the name and price,
/// on one line each, so six fit above the keyboard; VoiceOver reads the description too. At accessibility sizes the
/// price goes below, so names stay readable.
struct ItemSuggestions: View {
    let suggestions: [ItemEditModel.Suggestion]
    let onPick: (SavedItem) -> Void
    /// The smallest comfortable touch target, growing with the text size.
    @ScaledMetric(relativeTo: .subheadline) private var rowHeight: CGFloat = 44
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Saved items"))
                .padding(.horizontal, Theme.rowPadding - 4)
                .padding(.top, 10)
            ForEach(suggestions) { suggestion in
                Button { onPick(suggestion.item) } label: { row(suggestion) }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: suggestion.spokenLabel))
                    // Drawn over the row, so the lines take no height from the six that fit.
                    .overlay(alignment: .top) {
                        if suggestion.id != suggestions.first?.id {
                            CardDivider()
                        }
                    }
            }
        }
        .background(Theme.background, in: .rect)
    }

    private func row(_ suggestion: ItemEditModel.Suggestion) -> some View {
        Group {
            switch ListRowLayout(typeSize) {
            case .beside:
                HStack(alignment: .firstTextBaseline, spacing: Theme.rowSpacing) {
                    Text(verbatim: suggestion.title)
                    Spacer(minLength: 0)
                    price(suggestion).layoutPriority(1)
                }
                .lineLimit(1)
            case .stacked:
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: suggestion.title).lineLimit(2)
                    price(suggestion).lineLimit(1)
                }
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .font(.subheadline.weight(.semibold))
        .padding(.horizontal, Theme.rowPadding)
        .frame(minHeight: max(44, rowHeight))
        .contentShape(.rect)
    }

    private func price(_ suggestion: ItemEditModel.Suggestion) -> some View {
        Text(verbatim: suggestion.price)
            .fontWeight(.regular)
            .fontDesign(.rounded)
            .monospacedDigit()
    }
}
