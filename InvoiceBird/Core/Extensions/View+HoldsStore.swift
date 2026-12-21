import SwiftUI

extension View {
    /// For a screen that reopening the store would close and lose: the Premium sheet and the editors, unsaved until ✓.
    /// While it's open, turning sync on or off waits.
    func holdsStore() -> some View {
        modifier(StoreHold())
    }
}

/// Holds the store once while the screen shows, however often it appears. Nothing in previews, which have no store.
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
