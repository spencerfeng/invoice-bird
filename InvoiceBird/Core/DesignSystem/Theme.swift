import SwiftUI

/// The shared look from the design canvas: teal accent, off-white background, white cards, SF Pro Rounded for headings
/// and numbers. Sizes are Dynamic Type styles matching the design at default size (15 pt subheadline, 13 footnote, 12
/// caption, 16 callout, 17 body, 28 title, 34 large title).
enum Theme {
    /// #0F766E light, #5EEAD4 dark. The Info.plist makes it the global accent (alerts, menus); it's also the root tint,
    /// since SwiftUI controls drew system blue without it.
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
