import SwiftUI

/// A card row for typing a number, as QuickBooks does it: tapping anywhere on the row starts typing at the end, and
/// a clear button shows meanwhile (decided with Spencer, 2026-12-24).
struct NumberFieldRow<Field: Hashable>: View {
    let title: LocalizedStringKey
    @Binding var text: String
    let prompt: String
    /// A currency symbol before the number.
    var symbol: String?
    /// Shown under the row; nil shows nothing.
    var error: String?
    var focus: FocusState<Field?>.Binding
    let field: Field
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let isFocused = focus.wrappedValue == field
        let isStacked = LabeledRowArrangement(typeSize).isStacked
        LabeledCardRow(Text(title), hidesLabelFromVoiceOver: true) {
            HStack(spacing: 8) {
                if let symbol {
                    Text(verbatim: symbol)
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityHidden(true)
                }
                TextField(title, text: $text, prompt: Text(verbatim: prompt))
                    // Under its label the field takes the whole line, so a long number scrolls instead of widening the
                    // row.
                    .fixedSize(horizontal: !isStacked, vertical: false)
                    .focused(focus, equals: field)
                    .keyboardType(.decimalPad)
                    .accessibilityLabel(Text(title))
                    // The first tap goes to the row: a tap on the field itself would put the cursor where it landed.
                    .allowsHitTesting(isFocused)
                if isFocused, !text.isEmpty {
                    clearButton
                }
            }
        }
        .contentShape(.rect)
        .onTapGesture { focus.wrappedValue = field }
        .fieldError(text: error, insets: .rowError)
    }

    private var clearButton: some View {
        Button { text = "" } label: {
            Label("Clear text", systemImage: "xmark.circle.fill")
                .labelStyle(.iconOnly)
                .font(.body)
                .foregroundStyle(Theme.secondaryText)
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        // Any larger and the icon fills its target, touching the cursor.
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        // The 44 pt target reaches past its place in the row: the icon sits at the row's end, and showing it doesn't
        // make the row taller.
        .padding(.leading, -8)
        .padding(.trailing, -12)
        .padding(.vertical, -8)
    }
}

extension NumberFieldRow {
    /// An item's rate, the price of one, on an invoice or saved.
    init(rate: Binding<String>, symbol: String, error: String?, focus: FocusState<Field?>.Binding, field: Field) {
        self.init(
            title: "Rate",
            text: rate,
            prompt: "0.00",
            symbol: symbol,
            error: error,
            focus: focus,
            field: field,
        )
    }
}

private struct NumberRowsPreview: View {
    @FocusState private var focus: Int?
    @State private var quantity = "1"
    @State private var rate = "19.80"

    var body: some View {
        Card {
            NumberFieldRow(title: "Quantity", text: $quantity, prompt: "1", focus: $focus, field: 0)
            CardDivider()
            NumberFieldRow(rate: $rate, symbol: "$", error: nil, focus: $focus, field: 1)
        }
        .padding()
        .frame(maxHeight: .infinity)
        .background(Theme.background)
        .onAppear { focus = 0 }
    }
}

#Preview("Number rows") {
    NumberRowsPreview()
}

#Preview("Number rows, dark") {
    NumberRowsPreview()
        .preferredColorScheme(.dark)
}

#Preview("Number rows, large text") {
    NumberRowsPreview()
        .dynamicTypeSize(.accessibility3)
}
