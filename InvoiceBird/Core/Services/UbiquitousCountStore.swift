import Foundation

/// The free plan's count in iCloud's key-value store: it follows the Apple Account to other devices and survives
/// deleting the app. When iCloud is off it keeps the value on this device, and the Keychain copy stands in.
@MainActor
final class UbiquitousCountStore: FreeCountStore {
    private static let key = "FreeInvoices"
    private let store = NSUbiquitousKeyValueStore.default

    func load() -> Data? {
        store.data(forKey: Self.key)
    }

    func save(_ data: Data) {
        store.set(data, forKey: Self.key)
    }

    /// Fetches what other devices saved, and announces each change made elsewhere from then on.
    /// Listening starts before the fetch, so a change the fetch brings in is never missed.
    func changes() -> AsyncStream<Void> {
        let notifications = NotificationCenter.default.notifications(
            named: NSUbiquitousKeyValueStore.didChangeExternallyNotification
        )
        let stream = AsyncStream { continuation in
            let following = Task {
                for await _ in notifications {
                    continuation.yield()
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in following.cancel() }
        }
        store.synchronize()
        return stream
    }
}
