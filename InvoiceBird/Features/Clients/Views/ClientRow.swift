import InvoiceKit
import SwiftUI

/// One client in the Clients list (board Clients): initials tile, name and email, and on the right what they owe
/// with a count under it.
struct ClientRow: View {
    let row: ClientList.Row
    /// Your business's currency, for "$0.00" when nothing is owed.
    let yourCurrency: Currency?
    @ScaledMetric(relativeTo: .subheadline) private var tileSize: CGFloat = 40
    @ScaledMetric(relativeTo: .caption2) private var countSize: CGFloat = 11

    var body: some View {
        Card {
            HStack(spacing: Theme.rowSpacing) {
                Text(verbatim: row.initials)
                    .font(.subheadline.bold())
                    .foregroundStyle(Theme.accent)
                    .frame(width: tileSize, height: tileSize)
                    .background(Theme.field, in: .rect(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: row.name)
                        .font(.subheadline.weight(.semibold))
                    if let email = row.email {
                        Text(verbatim: email)
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
                .lineLimit(1)
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: ClientList.amountText(
                        row.balance.owed,
                        yourCurrency: yourCurrency,
                        locale: .current,
                    ))
                    .font(.subheadline.weight(.semibold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
                    .foregroundStyle(amountColor)
                    Text(verbatim: row.balance.count.text)
                        .font(.system(size: countSize))
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, Theme.rowPadding)
        }
        .accessibilityElement(children: .combine)
    }

    private var amountColor: Color {
        switch row.balance.tone {
        case .overdue: Color(.statusOverdue)
        case .owed: .primary
        case .settled: Theme.secondaryText
        }
    }
}

extension ClientBalance.Count {
    /// "1 overdue", "1 draft", "3 invoices", "No invoices".
    var text: String {
        switch self {
        case let .overdue(count): String(localized: "\(count) overdue")
        case let .drafts(count): String(localized: "\(count) drafts")
        case let .invoices(count): String(localized: "\(count) invoices")
        case .none: String(localized: "No invoices")
        }
    }
}
