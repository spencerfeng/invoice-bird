import SwiftUI

/// Shared look: teal accent, SF Pro Rounded for headings and numbers, SF Pro for text, full light and dark.
/// Sizes come from Dynamic Type, so nothing here fixes a point size.
enum Theme {
    /// The teal accent, #0F766E light and #5EEAD4 dark. The Info.plist names it as the app's global accent (which
    /// alerts and menus use); it is also set as the root view's tint, because SwiftUI controls were drawing the
    /// system blue without it.
    static let accent = Color(.accent)
}
