import Foundation
import Testing

/// Guards on the project configuration that an incremental build would otherwise hide. See AGENTS.md.
struct ProjectConfigurationTests {
    @Test func `app target emits localizable strings`() throws {
        let lines = try RepoFile.meaningfulLines("project.yml")
        #expect(lines.contains("SWIFT_EMIT_LOC_STRINGS: YES"))
    }

    @Test func `a Debug build installs beside the App Store one, as Dev Invoice Bird`() {
        #expect(Bundle.main.bundleIdentifier == "com.spencerfeng.invoicebird.dev")
        #expect(Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String == "Dev Invoice Bird")
    }

    @Test func `iCloud container is named after the App Store bundle id, for Debug builds too`() throws {
        let entitlementsURL = RepoFile.root.appending(path: "InvoiceBird/InvoiceBird.entitlements")
        let entitlements = try #require(
            NSDictionary(contentsOf: entitlementsURL) as? [String: Any],
            "Run xcodegen generate to write the entitlements",
        )
        let containers = entitlements["com.apple.developer.icloud-container-identifiers"] as? [String]
        #expect(containers == ["iCloud.com.spencerfeng.invoicebird"])
        #expect(entitlements["com.apple.developer.icloud-services"] as? [String] == ["CloudKit"])
        // The free plan's counter lives in iCloud's key-value store (DESIGN.md, Free and Premium).
        #expect(
            entitlements["com.apple.developer.ubiquity-kvstore-identifier"] as? String
                == "$(TeamIdentifierPrefix)$(CFBundleIdentifier)"
        )
    }

    @Test func `app version comes from the xcconfig`() throws {
        let xcconfig = try RepoFile.meaningfulLines("Configuration/Base.xcconfig")
        func setting(_ name: String) -> String? {
            xcconfig.first { $0.hasPrefix("\(name) =") }?
                .dropFirst(name.count + 2)
                .trimmingCharacters(in: .whitespaces)
        }
        let info = Bundle.main.infoDictionary ?? [:]
        #expect(info["CFBundleShortVersionString"] as? String == setting("MARKETING_VERSION"))
        #expect(info["CFBundleVersion"] as? String == setting("CURRENT_PROJECT_VERSION"))
    }

    @Test func `the app's version has three parts, such as 1.0.0`() {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
        let parts = version.split(separator: ".", omittingEmptySubsequences: false)
        #expect(parts.count == 3 && parts.allSatisfy { !$0.isEmpty && $0.allSatisfy(\.isNumber) }, "\(version)")
    }
}
