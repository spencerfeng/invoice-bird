import SwiftUI

/// The invoice's screen in one column, as on the iPhone, or in two (board InvoiceWide): on the iPhone Duo's inner
/// screen with the list hidden, the summary, actions and Activity on the left and the PDF beside them.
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
    /// The narrowest the PDF's column gets: the larger page in its card.
    static var pdfMinWidth: CGFloat {
        widePageWidth + 2 * PDFThumbnailCard.pagePadding
    }

    /// The screen's side padding, both sides.
    static let sidePadding: CGFloat = 40

    /// The widest the two columns get together, centred on a wider screen.
    static let maxWidth: CGFloat = 900

    /// The narrowest screen that takes two columns.
    static var minWidth: CGFloat {
        leftWidth + gap + pdfMinWidth + sidePadding
    }

    /// Two columns only on a regular width screen wide enough for both, and not at accessibility text sizes, where
    /// the summary and buttons need the width more than the PDF does.
    init(width: CGFloat, sizeClass: UserInterfaceSizeClass?, typeSize: DynamicTypeSize) {
        let fits = sizeClass == .regular && width >= Self.minWidth
        self = fits && !typeSize.isAccessibilitySize ? .twoColumns : .oneColumn
    }
}
