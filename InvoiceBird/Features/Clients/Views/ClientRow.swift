import InvoiceKit
import SwiftUI

/// A client row (board Clients): initials, name and email, and what they owe with a count. At accessibility sizes they
/// stack: initials, then name and email, then the amount.
struct ClientRow: View {
    let row: ClientList.Row
    /// Your business's currency, for "$0.00" when nothing is owed.
    let yourCurrency: Currency?
    /// The client's own screen shows the email in full; lists keep it to one line.
    var showsFullEmail = false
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
                    // The tile goes above, so the name and email have the card's full width and wrap rather than
                    // being cut.
                    VStack(alignment: .leading, spacing: 6) {
                        InitialsTile(row.initials)
                        names
                            .fixedSize(horizontal: false, vertical: true)
                        amount(alignment: .leading)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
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
                emailText(email)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityLabel(Text(verbatim: email))
            }
        }
    }

    /// Never hyphenated, which would change how the address reads: cut in the middle in lists, or wrapped at its @ and
    /// dots on the client's screen.
    @ViewBuilder private func emailText(_ email: String) -> some View {
        if showsFullEmail {
            Text(verbatim: email.withEmailLineBreaks)
        } else {
            Text(verbatim: email)
                .lineLimit(1)
                .truncationMode(.middle)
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
