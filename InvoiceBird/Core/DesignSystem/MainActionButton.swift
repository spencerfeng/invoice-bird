import SwiftUI

/// The one main action on a screen: a full-width 54 pt accent capsule. When it can't be used yet it turns flat
/// grey, and the line above it says what's missing (boards OnboardTax, OnboardTaxError). Tapping it then does
/// nothing.
struct MainActionButton: View {
    let title: Text
    /// What's still needed, shown above the button while it's disabled. Already localized by the view model.
    var missing: String?
    /// An icon before the title, e.g. the envelope on Send invoice.
    var systemImage: String?
    let action: () -> Void

    init(
        title: LocalizedStringKey,
        missing: String? = nil,
        systemImage: String? = nil,
        action: @escaping () -> Void,
    ) {
        self.title = Text(title)
        self.missing = missing
        self.systemImage = systemImage
        self.action = action
    }

    /// A title already localized by a view model, e.g. "Get Premium · A$29.99".
    init(verbatim title: String, missing: String? = nil, action: @escaping () -> Void) {
        self.title = Text(verbatim: title)
        self.missing = missing
        systemImage = nil
        self.action = action
    }

    var body: some View {
        VStack(spacing: 10) {
            if let missing {
                Text(verbatim: missing)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }
            Button(action: action) {
                Label {
                    title
                } icon: {
                    if let systemImage {
                        Image(systemName: systemImage)
                    }
                }
                .labelStyle(.titleAndIcon)
                .font(.body.bold())
                .foregroundStyle(missing == nil ? Theme.onAccent : Theme.secondaryText)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(missing == nil ? Theme.accent : Theme.line, in: .capsule)
            }
            .buttonStyle(.plain)
            .disabled(missing != nil)
        }
    }
}

#if DEBUG
    #Preview("Main action, light and dark", traits: .sizeThatFitsLayout) {
        LightAndDark {
            MainActionButton(title: "Get started") {}
            MainActionButton(
                title: "Finish setup",
                missing: "Enter a rate, or turn on “I'm not registered for GST”.",
            ) {}
        }
    }
#endif
