import SwiftUI

/// A setup screen's frame (boards Onboarding to OnboardDone): the page background, a system bar with Back and the
/// page dots, scrolling content and the main button pinned at the bottom.
struct SetupPage<Content: View, Footer: View>: View {
    @Environment(\.horizontalSizeClass) private var sizeClass
    /// The page dot in the bar; nil hides the bar (the done screen).
    var page: Int?
    var onBack: (() -> Void)?
    /// 24 pt for the welcome and done screens, 16 pt for the steps with cards.
    var horizontalPadding: CGFloat = 16
    var topPadding: CGFloat = 28
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        NavigationStack {
            pageBody
                .toolbar {
                    if let onBack {
                        ToolbarItem(placement: .topBarLeading) {
                            Button("Back", systemImage: "chevron.left", action: onBack)
                                .barButtonColour()
                        }
                    }
                    if let page, sizeClass != .regular {
                        ToolbarItem(placement: .principal) {
                            SetupPageDots(page: page)
                        }
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbarVisibility(page == nil ? .hidden : .visible, for: .navigationBar)
        }
    }

    /// The page under the system bar, which holds Back and the dots. On a wide screen (the iPhone Duo unfolded) the
    /// content and the button keep to a readable width, centred, and the dots sit above them, centred on the
    /// content rather than on the bar, whose buttons are in the system's column at the side.
    private var pageBody: some View {
        VStack(spacing: 0) {
            if let page, sizeClass == .regular {
                SetupPageDots(page: page)
                    .padding(.top, 8)
            }
            ScrollView {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, topPadding)
                    .padding(.bottom, 16)
                    .readableWidth()
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
            footer
                .padding(.horizontal, horizontalPadding)
                .padding(.top, 8)
                .padding(.bottom, 6)
                .readableWidth()
        }
        .background(Theme.background)
    }
}
