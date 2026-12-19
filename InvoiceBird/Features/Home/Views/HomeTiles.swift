import InvoiceKit
import SwiftUI

/// Home's three tiles (decided with Spencer, 2026-12-20): Outstanding and Overdue with how many invoices, and Drafts.
/// Each opens Invoices on its chip: Outstanding on Unpaid, Overdue on Overdue, Drafts on Draft. Side by side, or one
/// under another at accessibility text sizes.
struct HomeTiles: View {
    let summary: HomeSummary
    let open: (InvoiceFilter) -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize ?
            AnyLayout(VStackLayout(spacing: 8)) :
            AnyLayout(HStackLayout(alignment: .top, spacing: 8))
        layout {
            ForEach(summary.tiles, id: \.chip) { tile in
                button(for: tile)
            }
        }
    }

    private func button(for tile: HomeSummary.Tile) -> some View {
        Button {
            open(tile.chip)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 3) {
                    Text(verbatim: tile.title)
                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .accessibilityHidden(true)
                }
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                Text(verbatim: tile.amount)
                    .font(.title3.weight(.bold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .foregroundStyle(tile.isAlert ? StatusStyle.color(for: .overdue) : .primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(verbatim: tile.caption)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card, in: .rect(cornerRadius: Theme.cardCornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                    .strokeBorder(Theme.line, lineWidth: 1)
            }
            .contentShape(.rect(cornerRadius: Theme.cardCornerRadius))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Shows these invoices"))
    }
}
