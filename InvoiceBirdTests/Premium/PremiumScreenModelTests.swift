import Foundation
@testable import Invoice_Bird
import StoreKit
import Testing

/// The Premium screen's buttons (board Premium): Get Premium and Restore Purchases, and what they say when they
/// can't finish.
@MainActor
final class PremiumScreenModelTests {
    /// UserDefaults of each test's own, removed when the test ends.
    private let suite = "PremiumScreenModelTests.\(UUID().uuidString)"

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    private func model(_ store: FakePremiumStore) -> (PremiumScreenModel, PremiumAccess) {
        let access = PremiumAccess(store: store, defaults: UserDefaults(suiteName: suite) ?? .standard)
        return (PremiumScreenModel(access: access), access)
    }

    @Test func `buying unlocks Premium; when the App Store fails the screen says so`() async {
        let store = FakePremiumStore(entitled: false)
        let (screen, access) = model(store)

        store.failure = URLError(.notConnectedToInternet)
        await screen.buy()
        #expect(access.isPremium == false)
        #expect(screen.problem == "The App Store couldn't finish. Check your connection and try again.")
        #expect(screen.isBusy == false)

        screen.problem = nil
        store.failure = nil
        await screen.buy()
        #expect(access.isPremium)
        #expect(screen.problem == nil)
    }

    @Test func `restore says when this Apple Account hasn't bought Premium`() async {
        let store = FakePremiumStore(entitled: false)
        let (screen, access) = model(store)

        #expect(await screen.restore() == false)
        #expect(screen.problem == "This Apple Account hasn't bought Premium, so there's nothing to restore.")

        store.ownedAfterSync = true
        screen.problem = nil
        #expect(await screen.restore(), "Settings then opens Premium restored")
        #expect(access.isPremium)
        #expect(screen.problem == nil)
    }

    @Test func `the buy button shows the App Store's price, or just Get Premium when it can't load`() async {
        let store = FakePremiumStore(entitled: false)
        let (screen, _) = model(store)
        #expect(screen.buyTitle == "Get Premium")

        await screen.loadPrice()
        #expect(screen.buyTitle == "Get Premium", "no product from the App Store")

        store.price = "A$29.99"
        await screen.loadPrice()
        #expect(screen.buyTitle == "Get Premium · A$29.99")
    }

    @Test func `cancelling the App Store's sign-in says nothing`() async {
        let store = FakePremiumStore(entitled: false)
        let (screen, _) = model(store)
        store.failure = StoreKitError.userCancelled

        await screen.restore()
        #expect(screen.problem == nil)
        await screen.buy()
        #expect(screen.problem == nil)
    }

    @Test func `a restore that can't reach the App Store says so`() async {
        let store = FakePremiumStore(entitled: false)
        let (screen, _) = model(store)
        store.failure = URLError(.notConnectedToInternet)

        await screen.restore()
        #expect(screen.problem == "The App Store couldn't finish. Check your connection and try again.")
    }

    @Test func `an Ask to Buy says Premium is waiting for approval`() async {
        let store = FakePremiumStore(entitled: false)
        let (screen, access) = model(store)
        store.nextPurchase = .pending

        await screen.buy()
        #expect(access.isPremium == false)
        #expect(screen.problem == "Waiting for approval. Premium unlocks as soon as it's approved.")
    }
}
