import SwiftUI

/// Shows an error under a field and announces it to VoiceOver when it appears. Drive `message` from
/// ``FieldFeedback`` so it appears after leaving the field and clears once the value is valid.
struct FieldError: ViewModifier {
    let message: LocalizedStringResource?
    /// Space around the message, e.g. to line it up under a card row's field.
    var insets = EdgeInsets()

    func body(content: Content) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            content
            if let message {
                FieldErrorText(message: message)
                    .padding(insets)
            }
        }
        .onChange(of: message.map { String(localized: $0) }) { _, newValue in
            if let newValue {
                AccessibilityNotification.Announcement(newValue).post()
            }
        }
    }
}

extension View {
    /// Shows `message` under the field (nil shows nothing), padded by `insets`.
    func fieldError(_ message: LocalizedStringResource?, insets: EdgeInsets = EdgeInsets()) -> some View {
        modifier(FieldError(message: message, insets: insets))
    }

    /// Shows a view model's already-localized error text (nil shows nothing). Labelled `text:` so a string
    /// literal still goes to the localized version above and reaches the string catalog.
    func fieldError(text message: String?, insets: EdgeInsets = EdgeInsets()) -> some View {
        fieldError(message.map { LocalizedStringResource(stringLiteral: $0) }, insets: insets)
    }
}
