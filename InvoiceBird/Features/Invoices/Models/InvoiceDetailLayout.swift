import SwiftUI

/// The invoice screen in one column, or two on the Duo's inner screen with the list hidden (board InvoiceWide):
/// summary, actions and activity left, the PDF right.
enum InvoiceDetailLayout: Equatable {
    case oneColumn
    case twoColumns

    /// The left column's width, as the list column's.
    static let leftWidth: CGFloat = 340
    /// Between the columns.
    static let gap: CGFloat = 28
    /// The preview page's width in one column, as on the iPhone.
    static let pageWidth: CGFloat = 210
    /// The preview page's width beside the summary.
    static let widePageWidth: CGFloat = 300
    /// Between the preview page and its card's edges.
    static let pagePadding: CGFloat = 18
    /// The narrowest the PDF's column gets: the larger page in its card.
    static var pdfMinWidth: CGFloat {
        widePageWidth + 2 * pagePadding
    }

    /// The screen's side padding, both sides.
    static let sidePadding: CGFloat = 40

    /// The widest the two columns get together, centred on a wider screen.
    static let maxWidth: CGFloat = 900

    /// The narrowest screen that takes two columns.
    static var minWidth: CGFloat {
        leftWidth + gap + pdfMinWidth + sidePadding
    }

    /// Two columns only on a wide enough regular width screen, not at accessibility sizes, where the summary and
    /// buttons need the width more.
    init(width: CGFloat, sizeClass: UserInterfaceSizeClass?, typeSize: DynamicTypeSize) {
        let fits = sizeClass == .regular && width >= Self.minWidth
        self = fits && !typeSize.isAccessibilitySize ? .twoColumns : .oneColumn
    }
}
