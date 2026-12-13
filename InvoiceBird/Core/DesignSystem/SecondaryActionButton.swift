import SwiftUI

/// A second action: the main capsule's shape with a neutral glass fill and the regular label colour. A destructive
/// one has a red label; confirm it first with ``SwiftUI/View/confirmDestructive(_:isPresented:message:action:)``
/// (DESIGN.md: never a white destructive button).
struct SecondaryActionButton: View {
    let title: LocalizedStringKey
    var systemImage: String?
    var role: ButtonRole?
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            label
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .foregroundStyle(role == .destructive ? Color.red : Color.primary)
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
            SecondaryActionButton(title: "Share PDF", systemImage: "square.and.arrow.up") {}
            SecondaryActionButton(title: "Go to Invoices") {}
            SecondaryActionButton(title: "Archive client", role: .destructive) {}
        }
    }
#endif
