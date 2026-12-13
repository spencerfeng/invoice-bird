import SwiftUI

/// Shared look, from the design canvas's palette (every board's `t` tokens): teal accent, a cool off-white
/// background with white cards, SF Pro Rounded for headings and numbers, SF Pro for text, full light and dark.
/// Sizes come from Dynamic Type text styles chosen to match the design's points at the default size
/// (15 pt = subheadline, 13 = footnote, 12 = caption, 16 = callout, 17 = body, 28 = title, 34 = large title).
enum Theme {
    /// #0F766E light, #5EEAD4 dark. The Info.plist names it as the app's global accent (alerts and menus use it);
    /// it is also set as the root view's tint, because SwiftUI controls drew the system blue without it.
    static let accent = Color(.accent)
    /// Text and icons on the accent: white on the light teal, near-black on the bright dark teal.
    static let onAccent = Color(.onAccent)
    /// #F4F6F9 / #0D1117: every screen's ground.
    static let background = Color(.screenBackground)
    /// #FFFFFF / #161B24: cards, and the back and close circles.
    static let card = Color(.card)
    /// #E3E7EE / #252C38: card borders, dividers, disabled buttons.
    static let line = Color(.line)
    /// #5B6576 / #9AA4B5: subtitles, captions, values.
    static let secondaryText = Color(.secondaryText)
    /// #E9EDF2 / #1C2230: the grey boxes behind editable values, and number circles.
    static let field = Color(.field)
    /// #B42318 / #F87171: field errors and remove buttons.
    static let danger = Color(.danger)

    static let cardCornerRadius: CGFloat = 16
    static let fieldCornerRadius: CGFloat = 8
    /// A card row's inset from the card's edges, and the gap between its parts.
    static let rowPadding: CGFloat = 14
    static let rowSpacing: CGFloat = 12
}
