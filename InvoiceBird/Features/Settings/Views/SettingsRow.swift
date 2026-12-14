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
        CardRow {
            title.foregroundStyle(.primary)
            Spacer(minLength: 8)
            Text(verbatim: value)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.trailing)
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
        }
        .contentShape(.rect)
    }
}

/// A Settings row whose value opens a menu of choices. On the Tax board the value is in the accent with ↕; on
/// the Settings board it's grey like any value, except Send with, in the accent.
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
        CardRow {
            // The menu carries the title for VoiceOver, so it isn't read twice.
            Text(title).accessibilityHidden(true)
            Spacer(minLength: 8)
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
