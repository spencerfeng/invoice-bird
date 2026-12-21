@testable import Invoice_Bird
import Testing

struct BackgroundFoldTests {
    @Test func `folding with the tab on screen rebuilds its stack at once`() {
        var fold = BackgroundFold()

        let now = fold.sizeClassChanged(tabShowing: true)
        let later = fold.tabShown()

        #expect(now)
        #expect(!later, "nothing left waiting")
    }

    @Test func `folding with the tab in the background waits until the tab shows`() {
        var fold = BackgroundFold()

        let now = fold.sizeClassChanged(tabShowing: false)
        let shown = fold.tabShown()
        let shownAgain = fold.tabShown()

        #expect(!now)
        #expect(shown)
        #expect(!shownAgain, "applied once")
    }

    @Test func `folding and unfolding in the background is applied once, as the tab now is`() {
        var fold = BackgroundFold()

        let folded = fold.sizeClassChanged(tabShowing: false)
        let unfolded = fold.sizeClassChanged(tabShowing: false)
        let shown = fold.tabShown()
        let shownAgain = fold.tabShown()

        #expect(!folded && !unfolded)
        #expect(shown)
        #expect(!shownAgain)
    }

    @Test func `showing the tab with no fold meanwhile changes nothing`() {
        var fold = BackgroundFold()

        let shown = fold.tabShown()

        #expect(!shown)
    }
}
