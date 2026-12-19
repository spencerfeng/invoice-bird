@testable import Invoice_Bird
import SwiftUI
import Testing

struct ReadableWidthTests {
    @Test func `a compact screen keeps its own margins`() {
        #expect(ReadableWidth.sideMargin(containerWidth: 402, sizeClass: .compact) == 0)
        #expect(ReadableWidth.sideMargin(containerWidth: 1200, sizeClass: .compact) == 0)
    }

    @Test func `with no size class the margins stay as they are`() {
        #expect(ReadableWidth.sideMargin(containerWidth: 1200, sizeClass: nil) == 0)
    }

    @Test func `a regular screen wider than the reading width centres the content`() {
        // The iPhone Duo's inner screen, less the system column on the right.
        let margin = ReadableWidth.sideMargin(containerWidth: 801, sizeClass: .regular)
        #expect(margin == 60.5)
        #expect(801 - 2 * margin == ReadableWidth.maxWidth)
    }

    @Test func `a regular screen narrower than the reading width adds no margin`() {
        #expect(ReadableWidth.sideMargin(containerWidth: 600, sizeClass: .regular) == 0)
        #expect(ReadableWidth.sideMargin(containerWidth: ReadableWidth.maxWidth, sizeClass: .regular) == 0)
    }
}
