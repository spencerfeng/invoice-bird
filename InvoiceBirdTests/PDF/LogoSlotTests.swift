import CoreGraphics
@testable import Invoice_Bird
import Testing

/// The PDF's logo slot (board TemplatesLogo): a logo scales to fit, and takes only the width it draws.
struct LogoSlotTests {
    @Test func `a square logo takes its own width, a wide one the slot's`() {
        let slot = CGSize(width: 170, height: 48)
        #expect(LogoSlot.drawnWidth(of: CGSize(width: 240, height: 240), in: slot) == 48)
        #expect(LogoSlot.drawnWidth(of: CGSize(width: 480, height: 120), in: slot) == 170)
        #expect(LogoSlot.drawnWidth(of: CGSize(width: 200, height: 100), in: slot) == 96)
    }

    @Test func `an image with no size takes the whole slot`() {
        #expect(LogoSlot.drawnWidth(of: .zero, in: CGSize(width: 170, height: 48)) == 170)
    }
}
