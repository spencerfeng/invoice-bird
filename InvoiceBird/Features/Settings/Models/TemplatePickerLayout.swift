import SwiftUI

/// The template screen as one section under another, or templates and colours in a column beside a large preview (board
/// Templates, Duo's inner screen). Content and order stay the same.
enum TemplatePickerLayout: Equatable {
    case stacked
    case sideBySide

    /// The side column: three thumbnails across, and the five colours plus custom in a row (344 pt).
    static let columnWidth: CGFloat = 360
    /// Between the column and the preview.
    static let gap: CGFloat = 28
    /// Around the page in the preview's card, each side.
    static let previewPadding: CGFloat = 18
    /// The screen's side padding, both sides.
    static let sidePadding: CGFloat = 32
    /// The narrowest the page gets beside the column.
    static let minPreviewWidth: CGFloat = 280
    /// The widest it gets, as on the board: a page the whole screen tall.
    static let maxPreviewWidth: CGFloat = 320
    /// The page in one column, as on the iPhone.
    static let stackedPreviewWidth: CGFloat = 240

    /// The narrowest screen that puts the preview beside the column.
    static var minWidth: CGFloat {
        columnWidth + gap + minPreviewWidth + 2 * previewPadding + sidePadding
    }

    /// Side by side only on a wide enough regular width screen, not at accessibility sizes, where names and notes need
    /// the full width.
    init(width: CGFloat, sizeClass: UserInterfaceSizeClass?, typeSize: DynamicTypeSize) {
        let fits = sizeClass == .regular && width >= Self.minWidth
        self = fits && !typeSize.isAccessibilitySize ? .sideBySide : .stacked
    }

    /// The page's width on a screen `width` wide: beside the column it takes what's left, up to the board's 320 pt.
    func previewWidth(in width: CGFloat) -> CGFloat {
        switch self {
        case .stacked:
            Self.stackedPreviewWidth
        case .sideBySide:
            min(Self.maxPreviewWidth, max(Self.minPreviewWidth, room(in: width)))
        }
    }

    /// What's left for the page beside the column.
    private func room(in width: CGFloat) -> CGFloat {
        (width - Self.sidePadding - Self.columnWidth - Self.gap - 2 * Self.previewPadding).rounded(.down)
    }
}
