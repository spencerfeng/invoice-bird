@testable import InvoiceKit
import Testing

struct PageBreaksTests {
    /// First page has 100 pt for lines, later pages 150 pt; the totals block needs 30 pt.
    private func split(_ heights: [Double]) -> [[Int]] {
        PageBreaks.split(lineHeights: heights, firstPage: 100, laterPages: 150, totals: 30)
    }

    @Test func `lines that fit with the totals stay on one page`() {
        #expect(split([20, 20, 20]) == [[0, 1, 2]])
        #expect(split([]) == [[]])
    }

    @Test func `lines that overflow carry on to the next page`() {
        #expect(split(Array(repeating: 20, count: 8)) == [[0, 1, 2, 3, 4], [5, 6, 7]])
    }

    @Test func `the totals never sit alone: the last line moves over with them`() {
        // 5 × 20 fills page one exactly, leaving no room for the totals.
        #expect(split(Array(repeating: 20, count: 5)) == [[0, 1, 2, 3], [4]])
    }

    @Test func `a line taller than a page still gets a page of its own`() {
        #expect(split([20, 400, 20]) == [[0], [1], [2]])
    }

    @Test func `a lone first-page line stays put, and the totals take a page of their own`() {
        #expect(split([90]) == [[0], []])
    }

    @Test func `totals too tall to join the last line get a page of their own`() {
        let heights = Array(repeating: 20.0, count: 5)
        #expect(PageBreaks.split(lineHeights: heights, firstPage: 100, laterPages: 150, totals: 140) == [
            [0, 1, 2, 3, 4], [],
        ])
    }
}
