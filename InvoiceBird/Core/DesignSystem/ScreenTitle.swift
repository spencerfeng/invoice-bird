import SwiftUI

/// A screen's large title in SF Pro Rounded, as a heading at the top of the screen's own content.
///
/// It lives in the content, not the bar: on iOS 27 the bar's own large title can't take a custom font, and a
/// custom view in its `.largeTitle` slot is skipped by VoiceOver (checked on a device). Content is always read.
/// The bar keeps the plain `navigationTitle` (for the back button and the app switcher) but shows no title text
/// of its own, so the title isn't drawn twice. Phase 8 adds the small title in the bar once a list scrolls past
/// this one.
struct ScreenTitle: View {
    let title: LocalizedStringKey

    var body: some View {
        Text(title)
            .font(.largeTitle.bold())
            .fontDesign(.rounded)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
            .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// Puts ``ScreenTitle`` at the top of the screen, on the page background, and leaves the bar without
    /// title text.
    func screenTitle(_ title: LocalizedStringKey) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Color.clear.accessibilityHidden(true)
                }
            }
            .safeAreaInset(edge: .top) {
                ScreenTitle(title: title)
            }
    }
}
