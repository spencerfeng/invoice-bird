/// A store that never sells Premium: the test host's, so tests never reach the App Store, and previews'.
@MainActor
final class OfflinePremiumStore: PremiumStore {
    func isEntitled() async -> Bool {
        false
    }

    func displayPrice() async -> String? {
        nil
    }

    func purchase() async throws -> PurchaseOutcome {
        .cancelled
    }

    func sync() async throws {}

    func changes() -> AsyncStream<Void> {
        AsyncStream { $0.finish() }
    }
}
