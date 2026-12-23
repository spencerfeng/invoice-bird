import SwiftUI

/// One line of a rate in setup's tax step: the tax's name, its % and, where it can go, a remove button. At
/// accessibility sizes the % goes below on a line of its own, where the longest rate still fits.
struct RateFieldsRow: View {
    struct Field {
        /// For VoiceOver.
        let label: LocalizedStringKey
        @Binding var text: String
        let error: String?

        init(_ label: LocalizedStringKey, text: Binding<String>, error: String?) {
            self.label = label
            _text = text
            self.error = error
        }
    }

    let name: Field
    let namePrompt: Text
    let percent: Field
    let removeTitle: LocalizedStringKey
    /// Nil hides the button.
    let onRemove: (() -> Void)?
    @ScaledMetric(relativeTo: .subheadline) private var percentWidth: CGFloat = 72
    @Environment(\.dynamicTypeSize) private var typeSize

    private static let errorInsets = EdgeInsets(
        top: 0,
        leading: Theme.rowPadding,
        bottom: 10,
        trailing: Theme.rowPadding,
    )
    private static let stackedErrorInsets = EdgeInsets(top: 6, leading: 0, bottom: 0, trailing: 0)

    var body: some View {
        switch ListRowLayout(typeSize) {
        case .beside:
            CardRow {
                nameField
                percentField(minWidth: boxWidth)
                removeButton
            }
            .fieldError(text: name.error ?? percent.error, insets: Self.errorInsets)
        case .stacked:
            CardRow {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: Theme.rowSpacing) {
                        nameField
                        removeButton
                    }
                    .fieldError(text: name.error, insets: Self.stackedErrorInsets)
                    percentField(minWidth: nil)
                        .fieldError(text: percent.error, insets: Self.stackedErrorInsets)
                }
                .padding(.vertical, 10)
            }
        }
    }

    /// Never below its default: at the smallest text sizes the longest rate needs more than the scaled width.
    private var boxWidth: CGFloat {
        max(72, percentWidth)
    }

    private var nameField: some View {
        TextField(name.label, text: name.$text, prompt: namePrompt)
            .fieldBox(isInvalid: name.error != nil)
    }

    /// Without a `minWidth` the box gives way when the line is short, so the % sign stays whole.
    private func percentField(minWidth: CGFloat?) -> some View {
        HStack(spacing: 4) {
            TextField(percent.label, text: percent.$text, prompt: Text("Rate"))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .fieldBox(isInvalid: percent.error != nil)
                .frame(minWidth: minWidth, maxWidth: boxWidth)
            Text(verbatim: "%")
                .foregroundStyle(Theme.secondaryText)
                .fixedSize()
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var removeButton: some View {
        if let onRemove {
            Button(removeTitle, systemImage: "minus.circle", action: onRemove)
                .labelStyle(.iconOnly)
                .font(.title3)
                .foregroundStyle(Theme.danger)
                .buttonStyle(.plain)
                .frame(minWidth: 32, minHeight: 32)
        }
    }
}
