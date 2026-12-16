import Foundation
@testable import Invoice_Bird
import Testing

/// The Keychain copy of the free plan's count, which survives deleting the app.
@MainActor
struct KeychainCountStoreTests {
    @Test func `the count is saved in the Keychain, replaced and read back`() {
        let store = KeychainCountStore(service: "KeychainCountStoreTests.\(UUID().uuidString)")
        defer { store.remove() }
        #expect(store.load() == nil)

        store.save(Data("one".utf8))
        store.save(Data("two".utf8))
        #expect(store.load() == Data("two".utf8))
    }
}
