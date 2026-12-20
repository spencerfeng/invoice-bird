@testable import Invoice_Bird
import SwiftUI
import Testing

struct ListRowLayoutTests {
    @Test(arguments: [DynamicTypeSize.xSmall, .large, .xxxLarge])
    func `at standard text sizes a row keeps the amount beside the name`(size: DynamicTypeSize) {
        #expect(ListRowLayout(size) == .beside)
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5])
    func `at accessibility text sizes the amount goes under the name`(size: DynamicTypeSize) {
        #expect(ListRowLayout(size) == .stacked)
    }
}
