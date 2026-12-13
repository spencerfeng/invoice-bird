import SwiftUI

/// A field's error, under the field: red text with a "!" in a circle (as on the OnboardTaxError board).
struct FieldErrorText: View {
    let message: LocalizedStringResource

    var body: some View {
        Label {
            Text(message)
        } icon: {
            Image(systemName: "exclamationmark.circle")
        }
        .font(.footnote)
        .foregroundStyle(.red)
    }
}
