import SwiftUI

/// A tab screen's title (boards Invoices, Clients, Settings): 30 pt bold SF Pro Rounded, 20 pt from the edge, as a
/// heading at the top of the screen's own content, with an optional button such as + on the same row.
///
/// It lives in the content, not the bar: on iOS 27 the bar's own large title can't take a custom font, and a
/// custom view in its `.largeTitle` slot is skipped by VoiceOver (checked on a device). Content is always read.
/// The bar is hidden on a tab's root, as on the boards; the plain `navigationTitle` stays, for the back button of
/// screens pushed from here. Phase 8 may bring back a small title in the bar once a list scrolls past this one.
struct ScreenTitle<Trailing: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder let trailing: Trailing
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 30

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: size, weight: .bold, design: .rounded))
                .tracking(-0.6)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            trailing
        }
        .frame(minHeight: 44)
        .padding(.horizontal, 20)
        .padding(.top, 6)
        .padding(.bottom, 8)
    }
}

extension View {
    /// Puts ``ScreenTitle`` at the top of the screen, on the page background, and leaves the bar without
    /// title text.
    func screenTitle(_ title: LocalizedStringKey) -> some View {
        screenTitle(title) { EmptyView() }
    }

    /// The same, with `trailing` (such as an ``AddButton``) on the title's row.
    func screenTitle(_ title: LocalizedStringKey, @ViewBuilder trailing: () -> some View) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle(title)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .safeAreaInset(edge: .top, spacing: 0) {
                ScreenTitle(title: title, trailing: trailing)
                    .background(Theme.background)
            }
    }
}
