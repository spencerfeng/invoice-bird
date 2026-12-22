import SwiftUI

/// How a label-and-value card row lays out at a text size: side by side at standard sizes, the label above at
/// accessibility sizes, as Apple's Settings does, so neither breaks mid-word.
struct LabeledRowArrangement: Equatable {
    let isStacked: Bool
    /// The label column's width; nil when the label is as wide as its text.
    let labelWidth: CGFloat?
    /// How the value's text lines up.
    let valueAlignment: TextAlignment
    /// How far past the row padding the value starts, for error text lined up under it.
    let valueInset: CGFloat

    init(_ typeSize: DynamicTypeSize, labelColumn: CGFloat? = nil) {
        isStacked = ListRowLayout(typeSize) == .stacked
        labelWidth = isStacked ? nil : labelColumn
        valueAlignment = isStacked || labelColumn != nil ? .leading : .trailing
        valueInset = isStacked ? 0 : labelColumn.map { $0 + Theme.rowSpacing } ?? 0
    }
}

/// A card row of a label and its value, laid out by ``LabeledRowArrangement``. With `labelColumn` the labels line up
/// in a column (forms); without it the value sits at the row's end. The accessory (a chevron) stays at the end.
struct LabeledCardRow<Value: View, Accessory: View>: View {
    let label: Text
    var labelColumn: CGFloat?
    var minHeight: CGFloat = 46
    var font: Font = .subheadline
    /// For a value that's a control carrying the label itself, so VoiceOver doesn't read it twice.
    var hidesLabelFromVoiceOver = false
    @ViewBuilder let value: Value
    @ViewBuilder let accessory: Accessory
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let arrangement = LabeledRowArrangement(typeSize, labelColumn: labelColumn)
        CardRow(minHeight: minHeight, font: font) {
            if arrangement.isStacked {
                VStack(alignment: .leading, spacing: 4) {
                    labelView
                    value.multilineTextAlignment(arrangement.valueAlignment)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 10)
            } else {
                labelView.frame(width: arrangement.labelWidth, alignment: .leading)
                if labelColumn == nil {
                    Spacer(minLength: 8)
                }
                value.multilineTextAlignment(arrangement.valueAlignment)
            }
            accessory
        }
    }

    private var labelView: some View {
        label.accessibilityHidden(hidesLabelFromVoiceOver)
    }
}

extension LabeledCardRow {
    init(
        _ label: Text,
        labelColumn: CGFloat? = nil,
        minHeight: CGFloat = 46,
        font: Font = .subheadline,
        hidesLabelFromVoiceOver: Bool = false,
        @ViewBuilder value: () -> Value,
        @ViewBuilder accessory: () -> Accessory,
    ) {
        self.label = label
        self.labelColumn = labelColumn
        self.minHeight = minHeight
        self.font = font
        self.hidesLabelFromVoiceOver = hidesLabelFromVoiceOver
        self.value = value()
        self.accessory = accessory()
    }
}

extension LabeledCardRow where Accessory == EmptyView {
    init(
        _ label: Text,
        labelColumn: CGFloat? = nil,
        minHeight: CGFloat = 46,
        font: Font = .subheadline,
        hidesLabelFromVoiceOver: Bool = false,
        @ViewBuilder value: () -> Value,
    ) {
        self.init(
            label,
            labelColumn: labelColumn,
            minHeight: minHeight,
            font: font,
            hidesLabelFromVoiceOver: hidesLabelFromVoiceOver,
            value: value,
        ) { EmptyView() }
    }
}

#Preview("Label and value rows") {
    VStack(spacing: 24) {
        Card {
            LabeledCardRow(Text(verbatim: "Currency")) { Text(verbatim: "AUD ($)") }
            CardDivider()
            LabeledCardRow(Text(verbatim: "Name"), labelColumn: 96) {
                TextField(text: .constant("Marlow Joinery")) { Text(verbatim: "Name") }
            }
        }
        Card {
            LabeledCardRow(Text(verbatim: "Currency")) { Text(verbatim: "AUD ($)") }
            CardDivider()
            LabeledCardRow(Text(verbatim: "Name"), labelColumn: 96) {
                TextField(text: .constant("Marlow Joinery")) { Text(verbatim: "Name") }
            }
        }
        .dynamicTypeSize(.accessibility3)
    }
    .padding()
    .background(Theme.background)
}
