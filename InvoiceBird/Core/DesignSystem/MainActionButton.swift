import SwiftUI

/// A screen's one main action: a full-width 54 pt accent capsule. Unusable, it turns flat grey, does nothing, and the
/// line above says what's missing (boards OnboardTax, OnboardTaxError).
struct MainActionButton: View {
    let title: Text
    /// What's still needed, shown above the button while it's disabled. Already localized by the view model.
    var missing: String?
    /// An icon before the title, e.g. the envelope on Send Invoice.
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

    /// A title already localized by a view model, such as the Premium price button's.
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
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, minHeight: 54)
                // A capsule at 54 pt; when a large title wraps it stays a rounded rectangle, as a capsule's ends would
                // cut into the text.
                .background(missing == nil ? Theme.accent : Theme.line, in: .rect(cornerRadius: 27))
            }
            .buttonStyle(.plain)
            .disabled(missing != nil)
        }
    }
}

#if DEBUG
    #Preview("Main action, light and dark", traits: .sizeThatFitsLayout) {
        LightAndDark {
            MainActionButton(title: "Get Started") {}
            MainActionButton(
                title: "Finish Setup",
                missing: "Enter a rate, or turn on “I'm not registered for GST”.",
            ) {}
        }
    }
#endif
