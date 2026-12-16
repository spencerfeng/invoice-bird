import Foundation
@testable import Invoice_Bird
import StoreKitTest
import Testing

/// The App Store side of Premium, against the StoreKit configuration file (StoreKit/Premium.storekit): buying,
/// a refund taking it away, a purchase made elsewhere showing up, Restore Purchases and Ask to Buy. Serialized:
/// the tests share the one StoreKit test session.
@MainActor
@Suite(.serialized)
struct AppStorePremiumStoreTests {
    /// The configuration file, read from the repo beside the tests.
    private static let configuration = URL(filePath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "StoreKit/Premium.storekit")

    /// A session that owns nothing. StoreKit clears transactions asynchronously, so this waits until the last
    /// test's purchase is really gone (the time limit bounds the wait).
    private func session() async throws -> SKTestSession {
        let session = try SKTestSession(contentsOf: Self.configuration)
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        let store = AppStorePremiumStore()
        while await store.isEntitled() {
            try await Task.sleep(for: .milliseconds(20))
        }
        return session
    }

    /// Buys Premium as if on another device, and waits for it to reach this one through the App Store's updates.
    private func buyElsewhere(_ session: SKTestSession, following store: AppStorePremiumStore) async throws {
        var changes = store.changes().makeAsyncIterator()
        try await session.buyProduct(identifier: AppStorePremiumStore.productID)
        _ = await changes.next()
    }

    @Test(
        .timeLimit(.minutes(1))
    ) func `buying Premium owns it, a refund takes it away, and a purchase elsewhere brings it back`() async throws {
        let session = try await session()
        let store = AppStorePremiumStore()

        #expect(await store.displayPrice() == "$19.99")
        #expect(await store.isEntitled() == false)

        #expect(try await store.purchase() == .purchased)
        #expect(await store.isEntitled())

        // A refund reaches the app through the App Store's updates, as the running app follows it.
        var changes = store.changes().makeAsyncIterator()
        let bought = try #require(session.allTransactions().first)
        try session.refundTransaction(identifier: bought.identifier)
        _ = await changes.next()
        #expect(await store.isEntitled() == false, "refunded")

        try await buyElsewhere(session, following: store)
        #expect(await store.isEntitled(), "bought on another device, as Restore Purchases finds it")
    }

    @Test(.timeLimit(.minutes(1))) func `restore finds Premium bought with this Apple Account`() async throws {
        let session = try await session()
        let store = AppStorePremiumStore()
        try await buyElsewhere(session, following: store)
        let access = PremiumAccess(
            store: store,
            defaults: UserDefaults(suiteName: #function) ?? .standard,
        )
        defer { UserDefaults.standard.removePersistentDomain(forName: #function) }

        #expect(try await access.restore() == .restored)
        #expect(access.isPremium)
    }

    @Test(.timeLimit(.minutes(1))) func `an Ask to Buy waits, then arrives once it's approved`() async throws {
        let session = try await session()
        session.askToBuyEnabled = true
        defer { session.askToBuyEnabled = false }
        let store = AppStorePremiumStore()

        #expect(try await store.purchase() == .pending)
        #expect(await store.isEntitled() == false)

        var changes = store.changes().makeAsyncIterator()
        let asked = try #require(session.allTransactions().first)
        try session.approveAskToBuyTransaction(identifier: asked.identifier)
        _ = await changes.next()
        #expect(await store.isEntitled())
    }
}
