import SwiftUI

/// Shows an error under a field and announces it to VoiceOver when it appears. Drive `message` from
/// ``FieldFeedback`` so it appears after leaving the field and clears once the value is valid.
struct FieldError: ViewModifier {
    let message: LocalizedStringResource?

    func body(content: Content) -> some View {
        VStack(alignment: .leading) {
            content
            if let message {
                FieldErrorText(message: message)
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
    /// Shows `message` under the field (nil shows nothing).
    func fieldError(_ message: LocalizedStringResource?) -> some View {
        modifier(FieldError(message: message))
    }
}
