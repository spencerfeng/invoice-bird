import SwiftUI

/// How a client or invoice card in a list lays out its parts. At standard text sizes the amount sits beside the name;
/// at accessibility sizes it goes under the name, so neither is cut to a letter or two or broken across lines (as
/// Home's tiles stack at those sizes).
enum ListRowLayout: Equatable {
    case beside
    case stacked

    init(_ typeSize: DynamicTypeSize) {
        self = typeSize.isAccessibilitySize ? .stacked : .beside
    }
}
