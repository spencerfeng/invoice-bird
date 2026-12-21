import SwiftUI

/// Folding or unfolding the Duo while Invoices or Clients is in the background rebuilds its stack once the tab shows.
/// Rebuilt out of sight, the invoice's bar came back broken (no back or ⋯).
struct BackgroundFold {
    private var waiting = false

    /// The size class changed: true to rebuild now; in the background it waits for ``tabShown()``.
    mutating func sizeClassChanged(tabShowing: Bool) -> Bool {
        if tabShowing {
            waiting = false
            return true
        }
        waiting = true
        return false
    }

    /// The tab came on screen: true when a fold or unfold is waiting, to rebuild for the size class now.
    mutating func tabShown() -> Bool {
        defer { waiting = false }
        return waiting
    }
}

extension EnvironmentValues {
    /// Whether this tab is the one on screen; true outside a tab (previews, sheets).
    @Entry var tabIsShowing = true
}
