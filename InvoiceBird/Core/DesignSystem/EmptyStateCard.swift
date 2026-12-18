import SwiftUI

/// An empty part of a screen that has other content (a client's invoices, an Invoices filter with no matches): a
/// card like the rows it stands in for. A screen with nothing else on it uses `ContentUnavailableView` instead.
struct EmptyStateCard: View {
    var systemImage = "doc.text"
    let title: LocalizedStringKey
    let message: LocalizedStringKey

    var body: some View {
        Card {
            HStack(spacing: Theme.rowSpacing) {
                Image(systemName: systemImage)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(width: 40, height: 40)
                    .background(Theme.accent.opacity(0.12), in: .circle)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, Theme.rowPadding)
            .padding(.vertical, 14)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview("Empty state card") {
    EmptyStateCard(title: "No drafts", message: "Invoices you haven't sent yet show here.")
        .padding()
        .background(Theme.background)
}

#Preview("Empty state card, dark") {
    EmptyStateCard(title: "No drafts", message: "Invoices you haven't sent yet show here.")
        .padding()
        .background(Theme.background)
        .preferredColorScheme(.dark)
}
