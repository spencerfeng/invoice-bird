import Foundation

/// The free plan's count in iCloud's key-value store: follows the account to other devices and survives deleting the
/// app. With iCloud off it stays local and the Keychain stands in.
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

    /// Fetches other devices' saves, then announces each change. Listening starts before the fetch, so nothing is
    /// missed.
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
