import SwiftUI

/// Home's by-month rows in one list, or in two columns under a taller chart (board HomeRows, option A, on the Duo's
/// inner screen). The tiles stay above either way.
enum HomeLayout: Equatable {
    case oneColumn
    case twoColumns

    /// A by-month column's minimum width: "September 2026" and its amount on one line at default text size (about 320
    /// pt at xxxLarge; the Duo's columns get about 417).
    static let monthsMinWidth: CGFloat = 260
    /// The screen's side padding, both sides.
    static let sidePadding: CGFloat = 32
    /// The widest Home's content gets, centred on a wider screen.
    static let maxWidth: CGFloat = 900

    /// The narrowest screen that puts By month in two columns.
    static var minWidth: CGFloat {
        2 * monthsMinWidth + sidePadding
    }

    /// Two columns only on a wide enough regular width screen, not at accessibility sizes, where each row needs the
    /// full width.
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

    /// By month's rows for `count` months: under 4 (this year, January to March) they stay in one column, as two left
    /// the right half all but empty (decided with Spencer, 2026-12-22). The chart keeps this layout's height.
    func byMonth(count: Int) -> HomeLayout {
        count < 4 ? .oneColumn : self
    }

    /// The rows split to read down the left column then the right; an odd one goes left.
    static func columns<Month>(of months: [Month]) -> (left: [Month], right: [Month]) {
        let split = (months.count + 1) / 2
        return (Array(months.prefix(split)), Array(months.dropFirst(split)))
    }
}
