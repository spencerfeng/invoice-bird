@testable import Invoice_Bird
import SwiftUI
import Testing

struct LabeledRowArrangementTests {
    @Test(arguments: [DynamicTypeSize.xSmall, .large, .xxxLarge])
    func `at standard sizes the value sits at the row's end beside its label`(size: DynamicTypeSize) {
        let arrangement = LabeledRowArrangement(size)
        #expect(!arrangement.isStacked)
        #expect(arrangement.labelWidth == nil)
        #expect(arrangement.valueAlignment == .trailing)
    }

    @Test(arguments: [DynamicTypeSize.large, .xxxLarge])
    func `a form keeps its labels in a column with the value starting after it`(size: DynamicTypeSize) {
        let arrangement = LabeledRowArrangement(size, labelColumn: 96)
        #expect(!arrangement.isStacked)
        #expect(arrangement.labelWidth == 96)
        #expect(arrangement.valueAlignment == .leading)
        #expect(arrangement.valueInset == 96 + Theme.rowSpacing)
    }

    /// From the first accessibility size (the largest standard one, xxxLarge, is covered above).
    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility5], [nil, 96] as [CGFloat?])
    func `at accessibility sizes the label goes above its value, both from the row's start`(
        size: DynamicTypeSize,
        column: CGFloat?,
    ) {
        let arrangement = LabeledRowArrangement(size, labelColumn: column)
        #expect(arrangement.isStacked)
        #expect(arrangement.labelWidth == nil)
        #expect(arrangement.valueAlignment == .leading)
        #expect(arrangement.valueInset == 0)
    }
}
