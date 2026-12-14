import Foundation

/// The detail's "Your address isn't on your invoices yet." hint (board InvoiceDetail): shown while the business
/// has no address, until the user adds one or dismisses it with ✕, which is for good.
struct AddressHint {
    static let dismissedKey = "AddressHintDismissed"

    private let settings: BusinessProfile
    private let defaults: UserDefaults

    init(settings: BusinessProfile, defaults: UserDefaults = .standard) {
        self.settings = settings
        self.defaults = defaults
    }

    @MainActor
    var isShown: Bool {
        !defaults.bool(forKey: Self.dismissedKey) && !hasAddress
    }

    func dismiss() {
        defaults.set(true, forKey: Self.dismissedKey)
    }

    /// Any field filled in counts: the PDF prints whatever there is.
    @MainActor
    private var hasAddress: Bool {
        guard let address = settings.address else { return false }
        return [address.street, address.street2, address.city, address.state, address.postcode]
            .contains { $0?.nilIfBlank != nil }
    }
}
