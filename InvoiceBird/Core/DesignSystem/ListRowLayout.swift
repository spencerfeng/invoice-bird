import SwiftUI

/// Side by side at standard sizes, one under another at accessibility sizes, so neither part is cut or broken: a list
/// card's name and amount, the invoice screen's action buttons (as Home's tiles stack).
enum ListRowLayout: Equatable {
    case beside
    case stacked

    init(_ typeSize: DynamicTypeSize) {
        self = typeSize.isAccessibilitySize ? .stacked : .beside
    }
}
