/// How a purchase ended.
enum PurchaseOutcome: Equatable {
    case purchased
    /// The user closed the App Store sheet.
    case cancelled
    /// Waiting for approval (Ask to Buy) or a payment problem to be fixed; it arrives later through `changes()`.
    case pending
}

/// Where Premium comes from: the App Store in the app, a stand-in in tests.
@MainActor
protocol PremiumStore: AnyObject {
    /// Whether the Premium purchase is currently owned (not refunded or revoked).
    func isEntitled() async -> Bool
    /// Premium's price in the user's App Store currency ("A$29.99"); nil when the product can't be loaded.
    func displayPrice() async -> String?
    /// Shows the App Store's purchase sheet for Premium.
    func purchase() async throws -> PurchaseOutcome
    /// Restore Purchases: asks the App Store to bring this Apple Account's purchases to the device (it may ask
    /// the user to sign in).
    func sync() async throws
    /// Fires whenever ownership may have changed: a refund, a purchase on another device, Ask to Buy approved.
    func changes() -> AsyncStream<Void>
}
