import Foundation
import Observation

/// Free or Premium, live (DESIGN.md, Free and Premium): starts from a cached flag for a quick launch, then the App
/// Store confirms.
@Observable
@MainActor
final class PremiumAccess {
    static let cacheKey = "PremiumCached"

    /// Why the one-time You're Premium screen should show (board PremiumThanks); nil once it has.
    enum Welcome: Equatable {
        case purchased, restored
    }

    private(set) var isPremium: Bool
    private(set) var welcome: Welcome?
    /// The App Store has answered at least once since launch.
    private(set) var hasAsked = false

    private let store: any PremiumStore
    private let defaults: UserDefaults
    /// Debug builds' `-DebugPremium YES`: Premium whatever the App Store says.
    private let forcePremium: Bool
    /// ``start()`` has run.
    @ObservationIgnored private var isStarted = false

    init(store: any PremiumStore, defaults: UserDefaults, forcePremium: Bool = false) {
        self.store = store
        self.defaults = defaults
        self.forcePremium = forcePremium
        isPremium = forcePremium || defaults.bool(forKey: Self.cacheKey)
    }

    /// The App Store's price, or nil if it can't load.
    func displayPrice() async -> String? {
        await store.displayPrice()
    }

    /// Asks the App Store whether Premium is owned, and remembers the answer for the next launch.
    func refresh() async {
        await record(premium: store.isEntitled())
        hasAsked = true
    }

    /// Whether Premium is certain: cached as Premium, or the App Store has answered. A new iPhone's cache says free,
    /// maybe wrongly, so setup waits.
    var isKnown: Bool {
        isPremium || hasAsked
    }

    /// Buys Premium. Throws only on App Store failure; cancelling isn't an error, and a pending Ask to Buy arrives
    /// later through updates.
    @discardableResult
    func purchase() async throws -> PurchaseOutcome {
        let outcome = try await store.purchase()
        if outcome == .purchased {
            record(premium: true)
            welcome = .purchased
        }
        return outcome
    }

    /// What Restore Purchases found.
    enum RestoreOutcome: Equatable {
        case restored
        /// This Apple Account hasn't bought Premium: the screen says so.
        case nothingToRestore
    }

    /// Restore Purchases (Settings and the Premium screen).
    func restore() async throws -> RestoreOutcome {
        try await store.sync()
        guard await store.isEntitled() else {
            record(premium: false)
            return .nothingToRestore
        }
        record(premium: true)
        welcome = .restored
        return .restored
    }

    /// You're Premium has been shown.
    func welcomeShown() {
        welcome = nil
    }

    /// Follows the App Store while the app runs: a refund removes Premium (DESIGN.md: local only, keep all data); a
    /// purchase elsewhere or approved Ask to Buy brings it, with the thanks screen.
    @discardableResult
    func followChanges() -> Task<Void, Never> {
        // Subscribed now, not when the task first runs, so nothing that happens meanwhile is missed.
        let changes = store.changes()
        return Task {
            for await _ in changes {
                let wasPremium = isPremium
                await refresh()
                if isPremium, !wasPremium {
                    welcome = .purchased
                }
            }
        }
    }

    /// Records Premium for now and the next launch. Losing it also drops an unseen thanks screen.
    private func record(premium: Bool) {
        isPremium = forcePremium || premium
        defaults.set(premium, forKey: Self.cacheKey)
        if !premium {
            welcome = nil
        }
    }
}

extension PremiumAccess {
    /// The app's Premium state, read by `Plan.isPremium`. In the test host (`INVOICE_BIRD_TESTS`) it's never Premium
    /// and never reaches the App Store, so tests can't affect each other.
    static let shared: PremiumAccess = {
        if ProcessInfo.processInfo.environment["INVOICE_BIRD_TESTS"] != nil {
            return PremiumAccess(
                store: OfflinePremiumStore(),
                defaults: UserDefaults(suiteName: "PremiumTests") ?? .standard,
            )
        }
        return PremiumAccess(store: AppStorePremiumStore(), defaults: .standard, forcePremium: debugPremium)
    }()

    /// Debug builds' `-DebugPremium YES`: Premium without buying. Always off in Release.
    private static var debugPremium: Bool {
        #if DEBUG
            UserDefaults.standard.bool(forKey: "DebugPremium")
        #else
            false
        #endif
    }

    /// For previews: never Premium, no App Store, throwaway defaults, so Restore in a preview can't touch the app's
    /// cache.
    static var preview: PremiumAccess {
        PremiumAccess(store: OfflinePremiumStore(), defaults: UserDefaults(suiteName: "PremiumPreview") ?? .standard)
    }

    /// At launch: follow the App Store, then confirm the cache. Only the first call runs, so a restarted root never
    /// follows twice.
    func start() async {
        guard !isStarted else { return }
        isStarted = true
        followChanges()
        await refresh()
    }
}
