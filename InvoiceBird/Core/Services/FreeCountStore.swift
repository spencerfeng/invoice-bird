import Foundation

/// Somewhere the free plan's count is kept: iCloud's key-value store, the Keychain, or memory (tests).
@MainActor
protocol FreeCountStore: AnyObject {
    func load() -> Data?
    func save(_ data: Data)
}

/// Kept for as long as the app runs: the test host's, and tests'.
@MainActor
final class MemoryCountStore: FreeCountStore {
    private var data: Data?

    init(data: Data? = nil) {
        self.data = data
    }

    func load() -> Data? {
        data
    }

    func save(_ data: Data) {
        self.data = data
    }
}
