import SwiftUI

/// The boards' square checkbox, on the right of a card row or before its label.
struct CheckboxToggleStyle: ToggleStyle {
    var boxFirst = false

    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 10) {
                if boxFirst {
                    box(configuration.isOn)
                    configuration.label
                    Spacer(minLength: 0)
                } else {
                    configuration.label
                    Spacer()
                    box(configuration.isOn)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? [.isToggle, .isSelected] : .isToggle)
    }

    private func box(_ isOn: Bool) -> some View {
        Image(systemName: isOn ? "checkmark.square.fill" : "square")
            .font(.title2)
            .foregroundStyle(isOn ? Theme.accent : Theme.secondaryText)
            .accessibilityHidden(true)
    }
}
