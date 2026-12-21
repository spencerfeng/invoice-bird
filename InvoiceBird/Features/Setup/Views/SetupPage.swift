import SwiftUI

/// A setup screen's frame (boards Onboarding to OnboardDone): background, a bar with Back and page dots, scrolling
/// content and the main button pinned at the bottom.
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

    /// The page under the bar. On a wide screen (the Duo unfolded) content and button keep a readable width, and the
    /// dots sit above them, centred on the content rather than the bar.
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
