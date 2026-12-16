import Foundation
import Security

/// The free plan's count in the Keychain: it survives deleting the app, comes back with an encrypted or iCloud
/// backup (not "this device only"), and stands in for iCloud's copy when iCloud is off. Not synced through iCloud
/// Keychain; iCloud's key-value store does that.
@MainActor
final class KeychainCountStore: FreeCountStore {
    static let shared = KeychainCountStore(service: "com.spencerfeng.invoicebird.free-invoices")

    private let service: String

    init(service: String) {
        self.service = service
    }

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service]
    }

    func load() -> Data? {
        var lookup = query
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        guard SecItemCopyMatching(lookup as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    func save(_ data: Data) {
        let update = [kSecValueData as String: data]
        if SecItemUpdate(query as CFDictionary, update as CFDictionary) == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(item as CFDictionary, nil)
        }
    }

    /// Tests clean up after themselves.
    func remove() {
        SecItemDelete(query as CFDictionary)
    }
}
