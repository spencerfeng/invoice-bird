import SwiftUI

/// A part of the rate being edited: its name, a field for the number and the % sign, with any error under the field.
struct PercentRow: View {
    let title: String
    @Binding var text: String
    let error: String?
    @ScaledMetric(relativeTo: .subheadline) private var fieldWidth: CGFloat = 104
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            LabeledCardRow(Text(verbatim: title), hidesLabelFromVoiceOver: true) {
                HStack(spacing: Theme.rowSpacing) {
                    TextField("Rate", text: $text, prompt: Text(verbatim: "0"))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        // Capped so the % sign still fits beside it at the largest text sizes.
                        .frame(width: min(fieldWidth, 220))
                        .fieldBox(isInvalid: error != nil)
                        .accessibilityLabel(Text(verbatim: title))
                    Text(verbatim: "%")
                        .foregroundStyle(Theme.secondaryText)
                        // The row can offer this stack less than it needs, which cut the sign off.
                        .fixedSize()
                }
            }
            if let error {
                RateErrorText(text: error)
                    .padding(.horizontal, Theme.rowPadding)
                    .padding(.bottom, 10)
                    // Under the field: at the row's end, or at its start once the label is above it.
                    .frame(
                        maxWidth: .infinity,
                        alignment: LabeledRowArrangement(typeSize).isStacked ? .leading : .trailing,
                    )
            }
        }
    }
}

/// Already worded by the model, as setup's errors are.
struct RateErrorText: View {
    let text: String

    var body: some View {
        Label {
            Text(verbatim: text)
        } icon: {
            Image(systemName: "exclamationmark.circle.fill")
        }
        .font(.caption)
        .foregroundStyle(Theme.danger)
    }
}
