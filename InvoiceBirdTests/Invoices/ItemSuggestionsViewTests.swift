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
        let ground = UIColor(resource: .screenBackground).hex(in: scheme == .dark ? .dark : .light)
        #expect(try leftEdge(suggestions: 1, scheme, emptyStore()) == [ground])
    }

    private func lineCount(suggestions: Int, _ scheme: ColorScheme, _ store: ModelContainer) throws -> Int {
        let line = UIColor(resource: .line).hex(in: scheme == .dark ? .dark : .light)
        return try leftEdge(suggestions: suggestions, scheme, store).count { $0 == line }
    }

    /// The colours down the left edge, top to bottom, each run of one colour given once.
    private func leftEdge(suggestions: Int, _ scheme: ColorScheme, _ store: ModelContainer) throws -> [String] {
        let list = (0 ..< suggestions).map { index in
            ItemEditModel.Suggestion(
                item: savedItem("Web \(index)", 100, on: day(2026, 12, 1), in: store),
                title: "Web \(index)",
                detail: nil,
                price: "$100.00",
            )
        }
        let renderer = ImageRenderer(
            content: ItemSuggestions(suggestions: list) { _ in }
                .frame(width: 360)
                .background(Theme.card)
                .environment(\.colorScheme, scheme)
        )
        renderer.scale = 1
        let image = try #require(renderer.cgImage)
        let sRGB = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        var bytes = [UInt8](repeating: 0, count: image.height * 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try #require(CGContext(
                data: buffer.baseAddress,
                width: 1,
                height: image.height,
                bitsPerComponent: 8,
                bytesPerRow: 4,
                space: sRGB,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
            ))
            context.draw(image, in: CGRect(x: -2, y: 0, width: image.width, height: image.height))
        }
        let colors = stride(from: 0, to: bytes.count, by: 4).map {
            String(format: "#%02X%02X%02X", bytes[$0], bytes[$0 + 1], bytes[$0 + 2])
        }
        return colors.reduce(into: []) { runs, color in
            if runs.last != color {
                runs.append(color)
            }
        }
    }
}
