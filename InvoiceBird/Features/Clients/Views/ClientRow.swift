import InvoiceKit
import SwiftUI

/// One client in the Clients list (board Clients): initials tile, name and email, and on the right what they owe
/// with a count under it. At accessibility text sizes the amount and count go under the name and email.
struct ClientRow: View {
    let row: ClientList.Row
    /// Your business's currency, for "$0.00" when nothing is owed.
    let yourCurrency: Currency?
    @ScaledMetric(relativeTo: .caption2) private var countSize: CGFloat = 11
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Card {
            Group {
                switch ListRowLayout(typeSize) {
                case .beside:
                    HStack(spacing: Theme.rowSpacing) {
                        InitialsTile(row.initials)
                        names
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        amount(alignment: .trailing)
                    }
                case .stacked:
                    // The name and email have the card's width beside the tile and may wrap rather than be cut;
                    // the amount and count go under them.
                    HStack(alignment: .top, spacing: Theme.rowSpacing) {
                        InitialsTile(row.initials)
                        VStack(alignment: .leading, spacing: 6) {
                            names
                                .lineLimit(3)
                                .fixedSize(horizontal: false, vertical: true)
                            amount(alignment: .leading)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .padding(.vertical, 10)
            .padding(.horizontal, Theme.rowPadding)
        }
        .accessibilityElement(children: .combine)
    }

    private var names: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: row.name)
                .font(.subheadline.weight(.semibold))
            if let email = row.email {
                Text(verbatim: email)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
    }

    /// What they owe, with the count under it.
    private func amount(alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 2) {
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
