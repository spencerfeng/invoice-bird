import SwiftUI

/// The design's two-way switch (board OnboardTax, "Your prices are usually"): a grey track with the chosen
/// option on a raised card. VoiceOver reads each option as a button, the chosen one as selected.
struct SegmentedChoice<Value: Hashable>: View {
    let title: String
    @Binding var selection: Value
    let options: [(Value, String)]

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { value, label in
                let isOn = value == selection
                Button { selection = value } label: {
                    Text(verbatim: label)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .background {
                            if isOn {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Theme.card)
                                    .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1)
                            }
                        }
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .padding(2)
        .background(Theme.field, in: .rect(cornerRadius: 10))
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(verbatim: title))
    }
}
