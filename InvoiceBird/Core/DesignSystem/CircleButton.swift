import SwiftUI

/// The design's 44 pt circle for Back and Close: a white card with a hairline border and a soft shadow in light
/// mode, the icon in the text colour.
struct CircleButton: View {
    let title: LocalizedStringKey
    let systemImage: String
    let action: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: 44, height: 44)
                .background(Theme.card, in: .circle)
                .overlay { Circle().strokeBorder(Theme.line, lineWidth: 1) }
                .shadow(color: colorScheme == .dark ? .clear : .black.opacity(0.08), radius: 12, y: 8)
        }
        .buttonStyle(.plain)
    }
}
