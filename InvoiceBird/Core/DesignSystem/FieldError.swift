import SwiftUI

/// Shows an error under a field and announces it to VoiceOver. Drive `message` from ``FieldFeedback`` so it shows after
/// leaving the field and clears once valid.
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

extension EdgeInsets {
    /// For an error under a whole card row, lined up with the row's start.
    static let rowError = EdgeInsets(top: 0, leading: Theme.rowPadding, bottom: 10, trailing: Theme.rowPadding)
}

extension View {
    /// Shows `message` under the field (nil shows nothing), padded by `insets`.
    func fieldError(_ message: LocalizedStringResource?, insets: EdgeInsets = EdgeInsets()) -> some View {
        modifier(FieldError(message: message, insets: insets))
    }

    /// Shows already-localized text (nil shows nothing). Labelled `text:` so a literal still goes to the localized
    /// version above and into the catalog.
    func fieldError(text message: String?, insets: EdgeInsets = EdgeInsets()) -> some View {
        fieldError(message.map { LocalizedStringResource(stringLiteral: $0) }, insets: insets)
    }
}
