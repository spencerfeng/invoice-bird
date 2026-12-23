import Foundation
@testable import Invoice_Bird
import SwiftData
import SwiftUI
import Testing

/// The suggestions as drawn, read down their left edge, where there's no text.
@MainActor
struct ItemSuggestionsViewTests {
    @Test(arguments: [ColorScheme.light, .dark])
    func `a line separates each suggestion from the next, with none after the last`(scheme: ColorScheme) throws {
        let store = try emptyStore()
        #expect(try lineCount(suggestions: 1, scheme, store) == 0)
        #expect(try lineCount(suggestions: 3, scheme, store) == 2)
    }

    @Test(arguments: [ColorScheme.light, .dark])
    func `the suggestions sit on the screen's grey, not the card's white`(scheme: ColorScheme) throws {
        let ground = try RGB(.screenBackground, in: scheme)
        #expect(try leftEdge(suggestions: 1, scheme, emptyStore()) == [ground])
    }

    private func lineCount(suggestions: Int, _ scheme: ColorScheme, _ store: ModelContainer) throws -> Int {
        let line = try RGB(.line, in: scheme)
        return try leftEdge(suggestions: suggestions, scheme, store).count { $0 == line }
    }

    /// The colours down the left edge, top to bottom, each run of one colour given once.
    private func leftEdge(suggestions: Int, _ scheme: ColorScheme, _ store: ModelContainer) throws -> [RGB] {
        let list = (0 ..< suggestions).map { index in
            ItemEditModel.Suggestion(
                item: savedItem("Web \(index)", 100, on: day(2026, 12, 1), in: store),
                title: "Web \(index)",
                detail: nil,
                price: "$100.00",
            )
        }
        let drawn = try DrawnView(
            ItemSuggestions(suggestions: list) { _ in }.frame(width: 360),
            on: Theme.card,
            scheme: scheme,
            scale: 1,
        )
        return drawn.lines.compactMap(\.first).reduce(into: []) { runs, color in
            if runs.last != color {
                runs.append(color)
            }
        }
    }
}
