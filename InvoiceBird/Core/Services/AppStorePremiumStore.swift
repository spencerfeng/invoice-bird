import StoreKit

/// Premium from the App Store (StoreKit 2): one non-consumable, no subscription, no Family Sharing.
@MainActor
final class AppStorePremiumStore: PremiumStore {
    static let productID = "com.spencerfeng.invoicebird.premium"

    enum Failure: Error {
        /// The product didn't load (offline, or not in App Store Connect yet).
        case productUnavailable
        /// The App Store's receipt for the purchase couldn't be verified.
        case unverified
    }

    private var product: Product?

    private func loadProduct() async -> Product? {
        if let product {
            return product
        }
        product = try? await Product.products(for: [Self.productID]).first
        return product
    }

    func isEntitled() async -> Bool {
        for await result in Transaction.currentEntitlements(for: Self.productID) {
            if case let .verified(transaction) = result, transaction.revocationDate == nil {
                return true
            }
        }
        return false
    }

    func displayPrice() async -> String? {
        await loadProduct()?.displayPrice
    }

    func purchase() async throws -> PurchaseOutcome {
        guard let product = await loadProduct() else { throw Failure.productUnavailable }
        switch try await product.purchase() {
        case let .success(.verified(transaction)):
            await transaction.finish()
            return .purchased
        case .success(.unverified):
            throw Failure.unverified
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            return .cancelled
        }
    }

    func sync() async throws {
        try await AppStore.sync()
    }

    func changes() -> AsyncStream<Void> {
        AsyncStream { continuation in
            let following = Task {
                for await result in Transaction.updates {
                    if case let .verified(transaction) = result {
                        await transaction.finish()
                    }
                    continuation.yield()
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in following.cancel() }
        }
    }
}
