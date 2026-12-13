import SwiftUI

/// A field's error, under the field: 13 pt red text with a "!" in a circle (boards OnboardTaxError,
/// OnboardBusinessError).
struct FieldErrorText: View {
    let message: LocalizedStringResource

    var body: some View {
        Label {
            Text(message)
        } icon: {
            Image(systemName: "exclamationmark.circle")
                .imageScale(.small)
        }
        .font(.footnote)
        .foregroundStyle(Theme.danger)
    }
}
