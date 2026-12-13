import SwiftUI

/// A second action: the main button's 54 pt capsule as a white card with a hairline border, the label in the
/// text colour (board OnboardDone's Go to Invoices). A destructive one has a red label; confirm it first with
/// ``SwiftUI/View/confirmDestructive(_:isPresented:message:action:)`` (DESIGN.md: never a white destructive button).
struct SecondaryActionButton: View {
    private let title: Text
    private let systemImage: String?
    private let role: ButtonRole?
    private let action: () -> Void

    init(title: LocalizedStringKey, systemImage: String? = nil, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.title = Text(title)
        self.systemImage = systemImage
        self.role = role
        self.action = action
    }

    /// For a title a view model has already localized.
    init(verbatim title: String, role: ButtonRole? = nil, action: @escaping () -> Void) {
        self.title = Text(verbatim: title)
        systemImage = nil
        self.role = role
        self.action = action
    }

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
            Label { title } icon: { Image(systemName: systemImage) }
        } else {
            title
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
