import SwiftUI

/// Keeps a screen's content to a readable width on a wide screen, such as the iPhone Duo's inner screen, where a
/// phone layout stretched edge to edge leaves names and amounts a whole screen apart. Only for the regular
/// width size class: an iPhone, and the Duo folded, keep their layout exactly as it was. The background and the
/// scrolling area stay full width; only the content is centred.
enum ReadableWidth {
    /// The widest the content gets: a phone layout's cards and rows still read well at this width.
    static let maxWidth: CGFloat = 680

    /// The extra margin on each side that centres `maxWidth` of content in a container `containerWidth` wide. 0 for
    /// a compact (or unknown) width, and when the container is already narrow enough.
    static func sideMargin(containerWidth: CGFloat, sizeClass: UserInterfaceSizeClass?) -> CGFloat {
        guard sizeClass == .regular else { return 0 }
        return max(0, (containerWidth - maxWidth) / 2)
    }
}

extension View {
    /// For a `List`: centres its rows at ``ReadableWidth/maxWidth`` on a regular width screen. The margins widen the
    /// safe area rather than the content margins: a `List` takes the larger of its safe area and its content
    /// margins, so on the iPhone Duo, whose system column is on the right, content margins left the column off
    /// centre. The list still scrolls at the screen's edge, with its background full width. A `ScrollView`'s
    /// content takes ``readableWidth()`` instead.
    func readableListMargins() -> some View {
        modifier(ReadableListMargins())
    }

    /// At most ``ReadableWidth/maxWidth`` wide, centred, on a regular width screen: for a `ScrollView`'s content, and
    /// for content outside a scroll view, such as a button pinned under it.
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
            // Measured on a background outside the padding, so the padding can't change what's measured: measured
            // on the padded view itself, Settings went round in a layout loop on the Duo's inner screen.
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
