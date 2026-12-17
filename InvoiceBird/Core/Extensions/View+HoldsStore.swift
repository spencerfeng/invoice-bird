import SwiftUI

extension View {
    /// For a screen that reopening the store would close, losing what's on it: the Premium sheet (You're Premium)
    /// and the editors, whose changes aren't saved until ✓. While it's open, sync turning on or off waits.
    func holdsStore() -> some View {
        modifier(StoreHold())
    }
}

/// Holds the app's store once while the screen is on show, however often it appears. Nothing in previews,
/// which have no store.
private struct StoreHold: ViewModifier {
    @Environment(LiveStore.self) private var store: LiveStore?
    @State private var holding = false

    func body(content: Content) -> some View {
        content
            .onAppear {
                guard !holding else { return }
                holding = true
                store?.hold()
            }
            .onDisappear {
                guard holding else { return }
                holding = false
                store?.release()
            }
    }
}
