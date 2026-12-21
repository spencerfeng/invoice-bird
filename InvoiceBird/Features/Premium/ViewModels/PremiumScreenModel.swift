import Foundation
import Observation
import StoreKit

/// The Premium screen's buttons (board Premium) and Settings' restore: buy with the App Store's price, and restore.
/// Success brings the thanks screen (``PremiumAccess/welcome``); failure says why.
@Observable
@MainActor
final class PremiumScreenModel {
    private let premium: PremiumAccess
    /// A purchase or restore is under way: the buttons wait.
    private(set) var isBusy = false
    /// What couldn't be done, or what happens next, shown as an alert.
    var problem: String?
    /// The App Store's price, once loaded.
    private var displayPrice: String?

    init(access: PremiumAccess) {
        premium = access
    }

    /// The buy button's title with the price, or without it if it can't load.
    var buyTitle: String {
        guard let displayPrice else { return String(localized: "Get Premium") }
        return String(localized: "Get Premium · \(displayPrice)")
    }

    func loadPrice() async {
        displayPrice = await premium.displayPrice()
    }

    func buy() async {
        await run {
            if try await self.premium.purchase() == .pending {
                self.problem = String(localized: "Waiting for approval. Premium unlocks as soon as it's approved.")
            }
        }
    }

    /// Whether Premium came back, so Settings can open You're Premium.
    @discardableResult
    func restore() async -> Bool {
        var restored = false
        await run {
            if try await self.premium.restore() == .restored {
                restored = true
            } else {
                self.problem = String(
                    localized: "This Apple Account hasn't bought Premium, so there's nothing to restore."
                )
            }
        }
        return restored
    }

    private func run(_ action: () async throws -> Void) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        do {
            try await action()
        } catch StoreKitError.userCancelled {
            // Cancelling the App Store's sign-in isn't a problem to report.
        } catch {
            problem = String(localized: "The App Store couldn't finish. Check your connection and try again.")
        }
    }
}
