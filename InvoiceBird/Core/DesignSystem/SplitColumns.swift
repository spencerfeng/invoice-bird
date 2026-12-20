import SwiftUI

/// Invoices and Clients on the iPhone Duo's inner screen (the regular width size class): the list in the split
/// view's sidebar column, beside the selected invoice or client. The iPhone, and the Duo folded, keep the phone's
/// navigation stack.
enum SplitColumns {
    /// The list column's width (the Duo mockup's 340 pt): wide enough for a row's client, caption and amount.
    static let listWidth: CGFloat = 340
}

extension View {
    /// A list card's selected look beside the detail: the accent's tint and a ring in the accent. Unselected, the
    /// card is unchanged.
    func selectedCard(_ isSelected: Bool) -> some View {
        overlay {
            if isSelected {
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                    .fill(Theme.accent.opacity(0.1))
                    .strokeBorder(Theme.accent, lineWidth: 1.5)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The detail column with nothing selected: the system's empty view, on the page background.
struct NothingSelectedView: View {
    let title: LocalizedStringKey
    let systemImage: String

    var body: some View {
        ContentUnavailableView(title, systemImage: systemImage)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
    }
}

#Preview("Nothing selected") {
    NothingSelectedView(title: "No invoice selected", systemImage: "doc.text")
}

#Preview("Nothing selected, dark") {
    NothingSelectedView(title: "No client selected", systemImage: "person")
        .preferredColorScheme(.dark)
}
