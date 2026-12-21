import SwiftUI

/// How a list card lays out: the amount beside the name at standard sizes, under it at accessibility sizes, so neither
/// is cut or broken (as Home's tiles stack).
enum ListRowLayout: Equatable {
    case beside
    case stacked

    init(_ typeSize: DynamicTypeSize) {
        self = typeSize.isAccessibilitySize ? .stacked : .beside
    }
}
