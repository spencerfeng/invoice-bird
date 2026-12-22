@testable import Invoice_Bird
import Testing

struct ShareFinishTests {
    @Test func `a send reported while the sheet is open closes it, then asks`() {
        #expect(ShareFinish(sending: true, completed: true, sheet: .open) == .closeThenAsk)
    }

    @Test func `a send reported after the sheet already closed asks at once`() {
        #expect(ShareFinish(sending: true, completed: true, sheet: .closed) == .askNow)
    }

    @Test func `a send reported after another send or share started never asks`() {
        #expect(ShareFinish(sending: true, completed: true, sheet: .replaced) == .nothing)
    }

    @Test(arguments: [ShareFinish.Sheet.open, .closed, .replaced])
    func `a cancelled send never asks`(sheet: ShareFinish.Sheet) {
        #expect(ShareFinish(sending: true, completed: false, sheet: sheet) == (sheet == .open ? .close : .nothing))
    }

    @Test(arguments: [ShareFinish.Sheet.open, .closed, .replaced])
    func `sharing the PDF never asks`(sheet: ShareFinish.Sheet) {
        #expect(ShareFinish(sending: false, completed: true, sheet: sheet) == (sheet == .open ? .close : .nothing))
    }
}
