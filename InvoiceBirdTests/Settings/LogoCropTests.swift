import Foundation
@testable import Invoice_Bird
import Testing

/// The crop frame's maths (board LogoCrop): dragging a corner, and VoiceOver's crop actions.
struct LogoCropTests {
    private let whole = LogoCrop(x: 0, y: 0, width: 1, height: 1)

    @Test func `a corner moves by the drag from where it was, inside the image and never under a tenth`() {
        let moved = whole.moving(.topLeading, by: CGSize(width: 0.2, height: 0.1))
        #expect(moved == LogoCrop(x: 0.2, y: 0.1, width: 0.8, height: 0.9))

        #expect(whole.moving(.topTrailing, by: CGSize(width: -0.2, height: 0.1)) == LogoCrop(
            x: 0,
            y: 0.1,
            width: 0.8,
            height: 0.9,
        ))
        #expect(whole.moving(.bottomLeading, by: CGSize(width: 0.2, height: -0.1)) == LogoCrop(
            x: 0.2,
            y: 0,
            width: 0.8,
            height: 0.9,
        ))

        let outside = whole.moving(.bottomTrailing, by: CGSize(width: 0.5, height: 0.5))
        #expect(outside == whole)

        let tiny = whole.moving(.bottomTrailing, by: CGSize(width: -0.95, height: -0.95))
        #expect(abs(tiny.width - 0.1) < 0.0001)
        #expect(abs(tiny.height - 0.1) < 0.0001)
    }

    @Test func `voiceOver users can trim a side a step at a time`() {
        let trimmed = whole.trimming(.top).trimming(.leading)
        #expect(trimmed == LogoCrop(x: 0.05, y: 0.05, width: 0.95, height: 0.95))
        #expect(whole.trimming(.bottom) == LogoCrop(x: 0, y: 0, width: 1, height: 0.95))
    }

    @Test func `an edge moves only its own side, inside the image and never under a tenth`() {
        #expect(whole.moving(.top, by: CGSize(width: 0.3, height: 0.2)) == LogoCrop(
            x: 0,
            y: 0.2,
            width: 1,
            height: 0.8,
        ))
        #expect(whole.moving(.trailing, by: CGSize(width: -0.25, height: 0.4)) == LogoCrop(
            x: 0,
            y: 0,
            width: 0.75,
            height: 1,
        ))
        #expect(whole.moving(.leading, by: CGSize(width: -0.5, height: 0)) == whole)
        let tiny = whole.moving(.bottom, by: CGSize(width: 0, height: -0.99))
        #expect(abs(tiny.height - 0.1) < 0.0001)
    }
}
