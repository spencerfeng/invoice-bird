import InvoiceKit
import SwiftUI

/// An invoice in a list (board Invoices): the status colour bar, the client, "INV-0042 · Sent · due 21 Dec"
/// (in the Overdue colour when overdue), and the amount.
struct InvoiceRow: View {
    let row: InvoiceList.Row
    @ScaledMetric(relativeTo: .subheadline) private var barHeight: CGFloat = 38

    var body: some View {
        Card {
            HStack(spacing: Theme.rowSpacing) {
                // Decoration: the status is in the words beside it.
                Capsule()
                    .fill(StatusStyle.color(for: row.status))
                    .frame(width: 6, height: barHeight)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: row.clientName)
                        .font(.subheadline.weight(.semibold))
                    Text(verbatim: row.caption)
                        .font(.caption)
                        .foregroundStyle(row.status == .overdue ? StatusStyle.color(for: .overdue) : Theme
                            .secondaryText)
                }
                .lineLimit(1)
                Spacer(minLength: 8)
                Text(verbatim: row.amount)
                    .font(.callout.weight(.semibold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .foregroundStyle(row.status == .void ? Theme.secondaryText : Color.primary)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, Theme.rowPadding)
        }
        .opacity(row.status == .void ? 0.7 : 1)
        .accessibilityElement(children: .combine)
    }
}
