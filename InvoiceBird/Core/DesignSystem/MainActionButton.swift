import SwiftUI

/// The one main action on a screen: a full-width accent capsule. When it can't be used yet, it greys out and the
/// line under it says what's missing (DESIGN.md: tapping a grey button does nothing).
struct MainActionButton: View {
    let title: LocalizedStringKey
    /// What's still needed, shown under the button while it's disabled.
    var missing: LocalizedStringKey?
    let action: () -> Void

    var body: some View {
        VStack {
            Button(action: action) {
                Text(title)
                    .bold()
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
            .disabled(missing != nil)
            if let missing {
                MissingHint(text: missing)
            }
        }
    }
}

#if DEBUG
    #Preview("Main action, light and dark", traits: .sizeThatFitsLayout) {
        LightAndDark {
            MainActionButton(title: "Send invoice") {}
            MainActionButton(
                title: "Finish setup",
                missing: "Enter a rate, or turn on “I'm not registered for GST”.",
            ) {}
        }
    }
#endif
