import SwiftUI

/// Keeps content to a readable width on a wide screen such as the Duo's inner one. Regular width only: iPhones and the
/// folded Duo are unchanged. The background and scrolling area stay full width.
enum ReadableWidth {
    /// The widest the content gets: a phone layout's cards and rows still read well at this width.
    static let maxWidth: CGFloat = 680

    /// The side margin that centres `maxWidth` of content in `containerWidth`. 0 for compact width or a narrow
    /// container.
    static func sideMargin(containerWidth: CGFloat, sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        guard sizeClass == .regular else { return 0 }
        return max(0, (containerWidth - maxWidth) / 2)
    }
}

extension View {
    /// Centres a `List`'s rows on a regular width screen by widening the safe area: a `List` uses the larger of its
    /// safe area and content margins, and with content margins the Duo's right-hand system column pushed it off centre.
    /// For a `ScrollView`, use ``readableWidth()``.
    func readableListMargins() -> some View {
        modifier(ReadableListMargins())
    }

    /// At most ``ReadableWidth/maxWidth`` wide and centred on a regular width screen, for scroll view content or a
    /// button pinned under it.
    func readableWidth() -> some View {
        modifier(ReadableFrame())
    }
}

private struct ReadableListMargins: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass
    @State private var width: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .safeAreaPadding(.horizontal, ReadableWidth.sideMargin(containerWidth: width, sizeClass: sizeClass))
            // Measured on a background outside the padding: measured on the padded view, Settings looped on the Duo's
            // inner screen.
            .background {
                Color.clear
                    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
            }
    }
}

private struct ReadableFrame: ViewModifier {
    @Environment(\.horizontalSizeClass) private var sizeClass

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: sizeClass == .regular ? ReadableWidth.maxWidth : .infinity)
            .frame(maxWidth: .infinity)
    }
}

#if DEBUG
    extension PreviewTrait where T == Preview.ViewTraits {
        /// The iPhone Duo's inner screen as the app gets it: landscape, 951 × 669 pt.
        static var duoUnfolded: PreviewTrait<Preview.ViewTraits> {
            .fixedLayout(width: 951, height: 669)
        }
    }

    extension View {
        /// The regular width size class the Duo's inner screen gives, for a preview with ``duoUnfolded``.
        func duoUnfoldedSizeClasses() -> some View {
            environment(\.horizontalSizeClass, .regular)
                .environment(\.verticalSizeClass, .regular)
        }
    }
#endif
