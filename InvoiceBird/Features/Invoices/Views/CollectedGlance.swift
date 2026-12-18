import SwiftUI

/// The top of the Invoices card (decided with Spencer, 2026-12-18): "Collected ›", the newest 12 months' total and
/// a small bar a month, this month faded. Tapping it opens the Collected screen, which also shows each year.
struct CollectedGlance: View {
    let card: CollectedCard
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 28

    var body: some View {
        // At accessibility sizes the bars go under the words, which then have the card's whole width.
        let layout = typeSize.isAccessibilitySize ?
            AnyLayout(VStackLayout(alignment: .leading, spacing: 10)) :
            AnyLayout(HStackLayout(alignment: .center, spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text("Collected")
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                Text(verbatim: card.headline(for: .lastTwelveMonths))
                    .font(.system(size: headlineSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(verbatim: card.glanceCaption)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                if let note = card.otherCurrenciesNote {
                    Text(verbatim: note)
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                        .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            MiniBars(bars: card.bars(for: .lastTwelveMonths))
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 132)
                .frame(height: 48)
                .accessibilityHidden(true)
        }
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Shows each month and year"))
    }
}

/// Twelve bars scaled to the tallest month; a month with nothing in is a faint stub, so the row still reads.
private struct MiniBars: View {
    let bars: [CollectedCard.Bar]

    var body: some View {
        let tallest = max(bars.map(\.amount).max() ?? 0, 1)
        GeometryReader { proxy in
            HStack(alignment: .bottom, spacing: 3) {
                ForEach(bars) { bar in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(bar.amount > 0 ? Theme.accent.opacity(bar.isCurrent ? 0.4 : 1) : Theme.line)
                        .frame(height: max(proxy.size.height * bar.amount / tallest, 3))
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
    }
}
