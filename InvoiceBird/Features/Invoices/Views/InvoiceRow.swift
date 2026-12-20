import InvoiceKit
import SwiftUI

/// An invoice in a list (board Invoices): the status colour bar, the client, "INV-0042 · Sent · due 21 Dec"
/// (in the Overdue colour when overdue), and the amount; under the client at accessibility text sizes.
struct InvoiceRow: View {
    let row: InvoiceList.Row
    @ScaledMetric(relativeTo: .subheadline) private var barHeight: CGFloat = 38
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            Group {
                switch ListRowLayout(typeSize) {
                case .beside:
                    HStack(spacing: Theme.rowSpacing) {
                        statusBar
                            .frame(height: barHeight)
                        names
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        amount
                    }
                case .stacked:
                    // The client and caption have the card's width and may wrap rather than be cut; the amount
                    // goes under them, and the bar runs down beside all three.
                    VStack(alignment: .leading, spacing: 6) {
                        names
                            .lineLimit(3)
                            .fixedSize(horizontal: false, vertical: true)
                        amount
                    }
                    .padding(.leading, Self.barWidth + Theme.rowSpacing)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .leading) { statusBar }
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, Theme.rowPadding)
        }
        .opacity(row.status == .void ? 0.7 : 1)
        .accessibilityElement(children: .combine)
    }

    private static let barWidth: CGFloat = 6

    /// Decoration: the status is in the words beside it.
    private var statusBar: some View {
        Capsule()
            .fill(StatusStyle.color(for: row.status))
            .frame(width: Self.barWidth)
            .accessibilityHidden(true)
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: row.clientName)
                .font(.subheadline.weight(.semibold))
            Text(verbatim: row.caption)
                .font(.caption)
                .foregroundStyle(row.status == .overdue ? StatusStyle.color(for: .overdue) : Theme.secondaryText)
        }
    }

    private var amount: some View {
        Text(verbatim: row.amount)
            .font(.callout.weight(.semibold))
            .fontDesign(.rounded)
            .monospacedDigit()
            .foregroundStyle(row.status == .void ? Theme.secondaryText : Color.primary)
    }
}
