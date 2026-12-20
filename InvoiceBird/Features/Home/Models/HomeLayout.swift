import SwiftUI

/// Home's By month as one list, as on the iPhone, or with its rows in two columns under a taller, full-width chart
/// (board HomeRows, option A, on the iPhone Duo's inner screen). The three tiles stay in their row above either way.
enum HomeLayout: Equatable {
    case oneColumn
    case twoColumns

    /// The narrowest a column of By month's rows gets: "September 2026" and its amount on one line at the default text
    /// size. Larger standard sizes need more, about 320 pt at xxxLarge for "December 2026 so far" and its amount; the
    /// Duo's inner screen gives its columns about 417 pt.
    static let monthsMinWidth: CGFloat = 260
    /// The screen's side padding, both sides.
    static let sidePadding: CGFloat = 32
    /// The widest Home's content gets, centred on a wider screen.
    static let maxWidth: CGFloat = 900

    /// The narrowest screen that puts By month in two columns.
    static var minWidth: CGFloat {
        2 * monthsMinWidth + sidePadding
    }

    /// Two columns only on a regular width screen wide enough for both, and not at accessibility text sizes, where
    /// each row needs the whole width.
    init(width: CGFloat, sizeClass: UserInterfaceSizeClass?, typeSize: DynamicTypeSize) {
        let fits = sizeClass == .regular && width >= Self.minWidth
        self = fits && !typeSize.isAccessibilitySize ? .twoColumns : .oneColumn
    }

    /// The bars and their month labels at the default text size, before scaling: taller across the wide screen.
    var chartHeight: CGFloat {
        switch self {
        case .oneColumn: 104
        case .twoColumns: 170
        }
    }

    /// By month's rows, newest first, split to read down the left column and then the right; an odd one out goes on
    /// the left.
    static func columns<Month>(of months: [Month]) -> (left: [Month], right: [Month]) {
        let split = (months.count + 1) / 2
        return (Array(months.prefix(split)), Array(months.dropFirst(split)))
    }
}
