import Foundation
@testable import InvoiceKit
import Testing

struct RecentItemsTests {
    private struct Line: Equatable {
        var name = ""
        let text: String
        let used: Date

        var label: ItemLabel {
            ItemLabel(name: name, description: text)
        }
    }

    private func pick(_ lines: [Line], limit: Int = 3) -> [String] {
        RecentItems.pick(lines, limit: limit, label: \.label, usedAt: \.used).map(\.text)
    }

    @Test func `the newest lines come first, one per description`() {
        let lines = [
            Line(text: "Revisions", used: day("2026-11-01")),
            Line(text: "Stock photo", used: day("2026-12-01")),
            Line(text: " revisions ", used: day("2026-12-05")),
            Line(text: "Website page", used: day("2026-10-01")),
        ]
        #expect(pick(lines) == [" revisions ", "Stock photo", "Website page"])
    }

    @Test func `one line per name, whatever its description, and the newest wins`() {
        let lines = [
            Line(name: "Logo design", text: "Two concepts", used: day("2026-11-01")),
            Line(name: " logo design ", text: "Five concepts", used: day("2026-12-05")),
            Line(name: "Revisions", text: "Five concepts", used: day("2026-12-01")),
        ]
        #expect(pick(lines) == ["Five concepts", "Five concepts"])
    }

    @Test func `a line without a name goes by its description, next to names that say the same`() {
        let lines = [
            Line(text: "Logo design", used: day("2026-11-01")),
            Line(name: "Logo design", text: "Two concepts", used: day("2026-12-05")),
            Line(text: "Two concepts", used: day("2026-12-01")),
        ]
        #expect(pick(lines) == ["Two concepts", "Two concepts"])
    }

    @Test func `a name alone is enough for a chip`() {
        #expect(pick([Line(name: "Revisions", text: "", used: day("2026-12-01"))]) == [""])
    }

    @Test func `blank descriptions are skipped and the list stops at the limit`() {
        let lines = (1 ... 5).map { Line(text: "Item \($0)", used: day("2026-12-0\($0)")) } + [Line(
            text: "  ",
            used: day("2026-12-09"),
        )]
        #expect(pick(lines) == ["Item 5", "Item 4", "Item 3"])
    }

    @Test func `lines used at the same moment keep the order they came in`() {
        let sameDay = day("2026-12-07")
        let lines = ["Website page", "Revisions", "Stock photo"].map { Line(text: $0, used: sameDay) }
        for _ in 1 ... 20 {
            #expect(pick(lines) == ["Website page", "Revisions", "Stock photo"])
        }
    }
}
