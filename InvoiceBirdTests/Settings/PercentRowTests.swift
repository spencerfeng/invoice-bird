import Foundation
@testable import Invoice_Bird
import SwiftUI
import Testing

/// The rate sheet's percent row as drawn on each iPhone width.
@MainActor
struct PercentRowTests {
    /// The card's width on the narrowest, the usual and the widest iPhone: the screen less its 16 pt margins.
    @Test(
        arguments: [343, 370, 408] as [CGFloat],
        [DynamicTypeSize.xSmall, .large, .xLarge, .xxxLarge, .accessibility5],
    )
    func `the % sign is drawn whole beside the field`(width: CGFloat, size: DynamicTypeSize) throws {
        let row = PercentRow(title: "Rate", text: .constant(""), error: nil).frame(width: width)
        let sign = Text(verbatim: "%").font(.subheadline).foregroundStyle(Theme.secondaryText).padding(8)

        let drawn = try lastInkWidth(row, size)
        let whole = try lastInkWidth(sign, size)
        #expect(whole > 0)
        #expect(abs(drawn - whole) <= 2, "\(drawn) of \(whole) pixels")
    }

    /// The width in pixels of the last thing drawn on the row's right: columns with ink, up to the first clear one.
    private func lastInkWidth(_ view: some View, _ size: DynamicTypeSize) throws -> Int {
        let renderer = ImageRenderer(
            content: view
                .background(.white)
                .environment(\.dynamicTypeSize, size)
                .environment(\.colorScheme, .light)
        )
        renderer.scale = 3
        let image = try #require(renderer.cgImage)
        var gray = [UInt8](repeating: 255, count: image.width * image.height)
        try gray.withUnsafeMutableBytes { buffer in
            let context = try #require(CGContext(
                data: buffer.baseAddress,
                width: image.width,
                height: image.height,
                bitsPerComponent: 8,
                bytesPerRow: image.width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.none.rawValue,
            ))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        let hasInk = (0 ..< image.width).map { column in
            (0 ..< image.height).contains { gray[$0 * image.width + column] < 245 }
        }
        return hasInk.reversed().drop { !$0 }.prefix { $0 }.count
    }
}
