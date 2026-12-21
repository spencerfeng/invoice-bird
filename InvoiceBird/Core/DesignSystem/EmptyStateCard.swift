import SwiftUI

/// An empty part of a screen that has other content (a client's invoices, an Invoices filter with no matches): a
/// card like the rows it stands in for. A screen with nothing else on it uses `ContentUnavailableView` instead.
/// Hints use it too, with a link under their lines: the invoice screen's address hint (with a ✕) and the Template
/// screen's Premium card.
struct EmptyStateCard<Link: View>: View {
    var systemImage: String
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    /// Shows a ✕ (a 44 pt target) that calls this.
    var onDismiss: (() -> Void)?
    @ViewBuilder let link: Link

    init(
        systemImage: String = "doc.text",
        title: LocalizedStringKey,
        message: LocalizedStringKey,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder link: () -> Link,
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.onDismiss = onDismiss
        self.link = link()
    }

    private var hasLink: Bool {
        Link.self != EmptyView.self
    }

    var body: some View {
        Card {
            HStack(alignment: hasLink ? .top : .center, spacing: Theme.rowSpacing) {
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
                    if hasLink {
                        link
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.accent)
                            .padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let onDismiss {
                    Button("Dismiss", systemImage: "xmark", action: onDismiss)
                        .labelStyle(.iconOnly)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(Theme.secondaryText)
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                        .padding(.top, -8)
                }
            }
            .padding(.leading, Theme.rowPadding)
            .padding(.trailing, onDismiss == nil ? Theme.rowPadding : 2)
            .padding(.vertical, 14)
        }
        // One element to VoiceOver unless it has controls of its own.
        .accessibilityElement(children: hasLink || onDismiss != nil ? .contain : .combine)
    }
}

extension EmptyStateCard where Link == EmptyView {
    init(systemImage: String = "doc.text", title: LocalizedStringKey, message: LocalizedStringKey) {
        self.init(systemImage: systemImage, title: title, message: message) { EmptyView() }
    }
}

#Preview("Empty state card") {
    VStack(spacing: 12) {
        EmptyStateCard(title: "No drafts", message: "Invoices you haven't sent yet show here.")
        EmptyStateCard(
            systemImage: "building.2",
            title: "Add your address",
            message: "It isn't on your invoices yet.",
            onDismiss: {},
            link: { Button("Add Address") {} },
        )
    }
    .padding()
    .background(Theme.background)
}

#Preview("Empty state card, dark") {
    VStack(spacing: 12) {
        EmptyStateCard(title: "No drafts", message: "Invoices you haven't sent yet show here.")
        EmptyStateCard(
            systemImage: "building.2",
            title: "Add your address",
            message: "It isn't on your invoices yet.",
            onDismiss: {},
            link: { Button("Add Address") {} },
        )
    }
    .padding()
    .background(Theme.background)
    .preferredColorScheme(.dark)
}
