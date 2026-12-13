import SwiftUI

/// A second action: the main button's 54 pt capsule as a white card with a hairline border, the label in the
/// text colour (board OnboardDone's Go to Invoices). A destructive one has a red label; confirm it first with
/// ``SwiftUI/View/confirmDestructive(_:isPresented:message:action:)`` (DESIGN.md: never a white destructive button).
struct SecondaryActionButton: View {
    let title: LocalizedStringKey
    var systemImage: String?
    var role: ButtonRole?
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            label
                .font(.body.weight(.semibold))
                .foregroundStyle(role == .destructive ? Theme.danger : Color.primary)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(Theme.card, in: .capsule)
                .overlay { Capsule().strokeBorder(Theme.line, lineWidth: 1) }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var label: some View {
        if let systemImage {
            Label(title, systemImage: systemImage)
        } else {
            Text(title)
        }
    }
}

#if DEBUG
    #Preview("Second actions, light and dark", traits: .sizeThatFitsLayout) {
        LightAndDark {
            SecondaryActionButton(title: "Go to Invoices") {}
            SecondaryActionButton(title: "Share PDF", systemImage: "square.and.arrow.up") {}
            SecondaryActionButton(title: "Archive client", role: .destructive) {}
        }
    }
#endif
