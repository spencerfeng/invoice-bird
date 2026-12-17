import Foundation
import Observation

/// Free or Premium, live (DESIGN.md, Free and Premium): starts from a cached flag so launch is quick, then the
/// App Store confirms it.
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

    /// The App Store's price ("A$29.99"), or nil if it can't load.
    func displayPrice() async -> String? {
        await store.displayPrice()
    }

    /// Asks the App Store whether Premium is owned, and remembers the answer for the next launch.
    func refresh() async {
        await record(premium: store.isEntitled())
        hasAsked = true
    }

    /// Whether Premium is known for sure: the cached flag says Premium, or the App Store has answered. On a new
    /// iPhone the cache says free, which may be wrong, so setup waits for this.
    var isKnown: Bool {
        isPremium || hasAsked
    }

    /// Buys Premium. Throws only when the App Store fails; cancelling isn't an error, and Ask to Buy (pending)
    /// arrives later through the App Store's updates.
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

    /// Follows the App Store for as long as the app runs, so a refund takes Premium away (DESIGN.md: switch to
    /// local-only and keep all data), and a purchase elsewhere or an approved Ask to Buy brings it, with You're
    /// Premium.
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

    /// Records whether Premium is owned, for now and for the next launch's fast start. Losing it also drops a
    /// You're Premium not yet seen.
    private func record(premium: Bool) {
        isPremium = forcePremium || premium
        defaults.set(premium, forKey: Self.cacheKey)
        if !premium {
            welcome = nil
        }
    }
}

extension PremiumAccess {
    /// The app's Premium state, which `Plan.isPremium` reads. In the test host (the scheme sets
    /// `INVOICE_BIRD_TESTS`) it's never Premium and never reaches the App Store, so a test that buys Premium can't
    /// change what other tests see.
    static let shared: PremiumAccess = {
        if ProcessInfo.processInfo.environment["INVOICE_BIRD_TESTS"] != nil {
            return PremiumAccess(
                store: OfflinePremiumStore(),
                defaults: UserDefaults(suiteName: "PremiumTests") ?? .standard,
            )
        }
        return PremiumAccess(store: AppStorePremiumStore(), defaults: .standard, forcePremium: debugPremium)
    }()

    /// Debug builds' switch for trying Premium without buying it: the `-DebugPremium YES` launch argument.
    /// Always off in Release.
    private static var debugPremium: Bool {
        #if DEBUG
            UserDefaults.standard.bool(forKey: "DebugPremium")
        #else
            false
        #endif
    }

    /// For previews: never Premium, never the App Store, and its own throwaway defaults, so tapping Restore in a
    /// preview can't touch the app's cached flag.
    static var preview: PremiumAccess {
        PremiumAccess(store: OfflinePremiumStore(), defaults: UserDefaults(suiteName: "PremiumPreview") ?? .standard)
    }

    /// At launch: follow the App Store from then on, then confirm the cached flag with it. Only the first call
    /// does anything, so the root view starting again never follows the App Store twice.
    func start() async {
        guard !isStarted else { return }
        isStarted = true
        followChanges()
        await refresh()
    }
}
