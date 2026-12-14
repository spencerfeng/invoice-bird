import SwiftUI

/// A grouped card (design: white, 1 pt border, 16 pt corners). Put ``CardRow``s inside, with ``CardDivider``
/// between them.
struct Card<Content: View>: View {
    /// 16 pt; the Invoices summary card uses 22 pt.
    var cornerRadius: CGFloat = Theme.cardCornerRadius
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) {
            content
        }
        .background(Theme.card, in: .rect(cornerRadius: cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: cornerRadius)
                .strokeBorder(Theme.line, lineWidth: 1)
        }
    }
}

/// A card's row: at least 46 pt tall, 14 pt in from the card's edges, 15 pt text unless `font` says otherwise.
/// The font is a parameter because the row sets it on its contents, which a `.font` applied to the row from
/// outside can't override.
struct CardRow<Content: View>: View {
    var minHeight: CGFloat = 46
    var font: Font = .subheadline
    @ViewBuilder let content: Content

    var body: some View {
        HStack(spacing: Theme.rowSpacing) {
            content
        }
        .font(font)
        .padding(.horizontal, Theme.rowPadding)
        .frame(minHeight: minHeight)
    }
}

/// The full-width hairline between card rows.
struct CardDivider: View {
    var body: some View {
        Theme.line.frame(height: 1)
    }
}

/// A section's caption above a card: small capitals, grey, slightly spaced ("INVOICE NUMBERS").
struct SectionCaption: View {
    let text: String

    var body: some View {
        Text(verbatim: text.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(0.6)
            .foregroundStyle(Theme.secondaryText)
            .padding(.horizontal, 4)
            .padding(.bottom, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Help text under a card: 12 pt grey.
struct Footnote: View {
    let text: String

    var body: some View {
        Text(verbatim: text)
            .font(.caption)
            .foregroundStyle(Theme.secondaryText)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension View {
    /// The design's grey box behind an editable value, with a red ring while it shows an error.
    func fieldBox(isInvalid: Bool = false) -> some View {
        padding(.vertical, 6)
            .padding(.horizontal, 10)
            .background(Theme.field, in: .rect(cornerRadius: Theme.fieldCornerRadius))
            .overlay {
                if isInvalid {
                    RoundedRectangle(cornerRadius: Theme.fieldCornerRadius)
                        .strokeBorder(Theme.danger, lineWidth: 1.5)
                }
            }
    }
}
