import SwiftUI

/// A Settings row: the title on the left, the value in grey on the right, and a chevron when it opens a screen.
struct SettingsRow: View {
    let title: Text
    let value: String
    var showsChevron = false

    init(title: Text, value: String, showsChevron: Bool = false) {
        self.title = title
        self.value = value
        self.showsChevron = showsChevron
    }

    init(title: LocalizedStringKey, value: String, showsChevron: Bool = false) {
        self.init(title: Text(title), value: value, showsChevron: showsChevron)
    }

    var body: some View {
        LabeledCardRow(title.foregroundStyle(.primary)) {
            Text(verbatim: value)
                .foregroundStyle(Theme.secondaryText)
        } accessory: {
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
        }
        // Read as one, like a row inside a link, also where it's plain text (the tax screen's country).
        .accessibilityElement(children: .combine)
        .contentShape(.rect)
    }
}

/// A Settings row whose value opens a menu. On the Tax board the value is accent with ↕; on Settings it's grey, except
/// the send-with row in the accent.
struct SettingsMenuRow<Choices: View>: View {
    enum Look {
        /// The accent with ↕ (board TaxSettings).
        case menu
        /// Grey, as on the Settings board.
        case plain
        /// The accent, no ↕ (Settings › Send with).
        case accent
    }

    let title: LocalizedStringKey
    let value: String
    var look: Look = .menu
    @ViewBuilder let choices: Choices

    var body: some View {
        // The menu carries the title for VoiceOver, so it isn't read twice.
        LabeledCardRow(Text(title), hidesLabelFromVoiceOver: true) {
            Menu {
                choices
            } label: {
                HStack(spacing: 4) {
                    Text(verbatim: value)
                    if look == .menu {
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                }
                .foregroundStyle(look == .plain ? Theme.secondaryText : Theme.accent)
            }
            .accessibilityLabel(Text(title))
            .accessibilityValue(Text(verbatim: value))
        }
    }
}
