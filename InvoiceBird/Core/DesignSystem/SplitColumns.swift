import SwiftUI

/// Invoices and Clients on the Duo's inner screen: the list in the sidebar beside the selection. iPhones and the folded
/// Duo keep the stack.
enum SplitColumns {
    /// The list column's width (the Duo mockup's 340 pt): wide enough for a row's client, caption and amount.
    static let listWidth: CGFloat = 340
}

extension View {
    /// A selected list card beside the detail: an accent tint and ring.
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
    /// What to do next.
    let message: LocalizedStringKey

    var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
        } description: {
            Text(message)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
    }
}

#Preview("Nothing selected") {
    NothingSelectedView(
        title: "No invoice selected",
        systemImage: "doc.text",
        message: "Choose an invoice from the list.",
    )
}

#Preview("Nothing selected, dark") {
    NothingSelectedView(
        title: "No client selected",
        systemImage: "person",
        message: "Choose a client from the list.",
    )
    .preferredColorScheme(.dark)
}
