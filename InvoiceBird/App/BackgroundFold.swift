import SwiftUI

/// Folding or unfolding the iPhone Duo while Invoices or Clients is a background tab: its stack (or the list beside
/// the detail) is rebuilt once the tab shows. Rebuilt out of sight, the open invoice's bar came back broken (no back
/// or ⋯ on Invoices, ⋯ stuck as a blank button on Clients).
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
