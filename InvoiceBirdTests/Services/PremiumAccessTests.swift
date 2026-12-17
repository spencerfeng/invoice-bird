import Foundation
@testable import Invoice_Bird
import Testing

/// Premium state (DESIGN.md, Free and Premium): a cached flag for a fast start, confirmed by StoreKit, following
/// purchases, restores and refunds.
@MainActor
final class PremiumAccessTests {
    /// UserDefaults of each test's own (a new instance runs each test), so the cached flag never leaks between
    /// tests; removed when the test ends.
    private let suite = "PremiumAccessTests.\(UUID().uuidString)"

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suite)
    }

    private func freshDefaults() -> UserDefaults {
        UserDefaults(suiteName: suite) ?? .standard
    }

    @Test func `launch starts from the cached flag, then StoreKit confirms it`() async {
        let defaults = freshDefaults()
        defaults.set(true, forKey: PremiumAccess.cacheKey)
        let store = FakePremiumStore(entitled: false)
        let access = PremiumAccess(store: store, defaults: defaults)
        #expect(access.isPremium, "fast start from the cache")

        await access.refresh()
        #expect(access.isPremium == false, "StoreKit has the last word")
        #expect(defaults.bool(forKey: PremiumAccess.cacheKey) == false)
    }

    @Test func `whether Premium is known: from the cached flag, or once the App Store has answered`() async {
        let fresh = PremiumAccess(store: FakePremiumStore(entitled: true), defaults: freshDefaults())
        #expect(fresh.isKnown == false, "a new install's cache says free, which may be wrong")
        await fresh.refresh()
        #expect(fresh.isKnown)

        let cached = freshDefaults()
        cached.set(true, forKey: PremiumAccess.cacheKey)
        #expect(PremiumAccess(store: FakePremiumStore(entitled: true), defaults: cached).isKnown)
    }

    @Test func `a refund while the app is open takes Premium away, and a purchase elsewhere brings it`() async {
        let defaults = freshDefaults()
        let store = FakePremiumStore(entitled: true)
        let access = PremiumAccess(store: store, defaults: defaults)
        await access.refresh()
        #expect(access.isPremium)

        let following = access.followChanges()
        store.entitled = false
        store.announceChange()
        store.endChanges()
        await following.value
        #expect(access.isPremium == false)
        #expect(defaults.bool(forKey: PremiumAccess.cacheKey) == false, "the next launch starts free")
    }

    @Test func `a refund before You're Premium was seen never leaves it waiting`() async throws {
        let store = FakePremiumStore(entitled: false)
        let access = PremiumAccess(store: store, defaults: freshDefaults())
        try await access.purchase()
        #expect(access.welcome == .purchased)
        let following = access.followChanges()

        store.entitled = false
        store.announceChange()
        store.endChanges()
        await following.value
        #expect(access.isPremium == false)
        #expect(access.welcome == nil)
    }

    @Test func `an Ask to Buy approved later shows You're Premium`() async throws {
        let store = FakePremiumStore(entitled: false)
        let access = PremiumAccess(store: store, defaults: freshDefaults())
        store.nextPurchase = .pending
        #expect(try await access.purchase() == .pending)
        let following = access.followChanges()

        store.entitled = true
        store.announceChange()
        store.endChanges()
        await following.value
        #expect(access.isPremium)
        #expect(access.welcome == .purchased)
    }

    @Test func `starting twice follows the App Store once`() async {
        let store = FakePremiumStore(entitled: false)
        let access = PremiumAccess(store: store, defaults: freshDefaults())
        await access.start()
        await access.start()
        #expect(store.followers == 1)
        store.endChanges()
    }

    @Test func `buying unlocks Premium and shows You're Premium once; cancelling or waiting changes nothing`(
    ) async throws {
        let store = FakePremiumStore(entitled: false)
        let access = PremiumAccess(store: store, defaults: freshDefaults())

        store.nextPurchase = .cancelled
        #expect(try await access.purchase() == .cancelled)
        #expect(access.isPremium == false)
        #expect(access.welcome == nil)

        store.nextPurchase = .pending
        #expect(try await access.purchase() == .pending)
        #expect(access.isPremium == false, "Ask to Buy: it arrives later through the App Store's updates")

        store.nextPurchase = .purchased
        #expect(try await access.purchase() == .purchased)
        #expect(access.isPremium)
        #expect(access.welcome == .purchased)
        access.welcomeShown()
        #expect(access.welcome == nil, "shown once")
    }

    @Test func `restore brings Premium back with its own welcome, or says there's nothing to restore`() async throws {
        let store = FakePremiumStore(entitled: false)
        let access = PremiumAccess(store: store, defaults: freshDefaults())

        #expect(try await access.restore() == .nothingToRestore)
        #expect(access.isPremium == false)
        #expect(access.welcome == nil)

        store.ownedAfterSync = true
        #expect(try await access.restore() == .restored)
        #expect(access.isPremium)
        #expect(access.welcome == .restored)
        #expect(store.syncs == 2, "asks the App Store each time")
    }

    @Test func `the Debug switch makes the app Premium whatever the App Store says`() async {
        let access = PremiumAccess(
            store: FakePremiumStore(entitled: false),
            defaults: freshDefaults(),
            forcePremium: true,
        )
        #expect(access.isPremium)
        await access.refresh()
        #expect(access.isPremium)
    }
}

/// StoreKit stand-in: entitled or not, and what a purchase does.
@MainActor
final class FakePremiumStore: PremiumStore {
    var entitled: Bool
    var nextPurchase = PurchaseOutcome.purchased
    /// What the App Store finds when asked to restore.
    var ownedAfterSync = false
    private(set) var syncs = 0
    var price: String?
    /// Makes the next purchase or restore fail, as the App Store does offline.
    var failure: any Error?

    init(entitled: Bool) {
        self.entitled = entitled
    }

    private let (changeStream, changeContinuation) = AsyncStream.makeStream(of: Void.self)

    func isEntitled() async -> Bool {
        entitled
    }

    func purchase() async throws -> PurchaseOutcome {
        if let failure {
            throw failure
        }
        if nextPurchase == .purchased {
            entitled = true
        }
        return nextPurchase
    }

    func displayPrice() async -> String? {
        price
    }

    func sync() async throws {
        if let failure {
            throw failure
        }
        syncs += 1
        entitled = entitled || ownedAfterSync
    }

    /// How many times the app started following `changes()`.
    private(set) var followers = 0

    func changes() -> AsyncStream<Void> {
        followers += 1
        return changeStream
    }

    /// As `Transaction.updates` does after a refund or a purchase on another device.
    func announceChange() {
        changeContinuation.yield()
    }

    func endChanges() {
        changeContinuation.finish()
    }
}
