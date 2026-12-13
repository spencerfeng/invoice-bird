import SwiftUI

/// A setup screen's frame (boards Onboarding to OnboardDone): the page background, the header, scrolling
/// content and the main button pinned at the bottom.
struct SetupPage<Content: View, Footer: View>: View {
    /// The header's page dot; nil shows no header (the done screen).
    var page: Int?
    var onBack: (() -> Void)?
    /// 24 pt for the welcome and done screens, 16 pt for the steps with cards.
    var horizontalPadding: CGFloat = 16
    var topPadding: CGFloat = 28
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            if let page {
                SetupHeader(page: page, onBack: onBack)
            }
            ScrollView {
                content
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, topPadding)
                    .padding(.bottom, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .scrollBounceBehavior(.basedOnSize)
            footer
                .padding(.horizontal, horizontalPadding)
                .padding(.top, 8)
                .padding(.bottom, 6)
        }
        .background(Theme.background)
    }
}
