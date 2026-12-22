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

    /// The app uses only iOS's built-in, exempt encryption (HTTPS to iCloud and the App Store). Declaring it stops
    /// every upload waiting on App Store Connect's compliance question.
    @Test func `the app declares it uses no non-exempt encryption`() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "ITSAppUsesNonExemptEncryption") as? Bool == false)
    }

    /// XcodeGen's iOS preset sets iPhone and iPad on the target, over the project's setting, so the first Xcode Cloud
    /// builds declared iPad, which needs every orientation, and failed to reach App Store Connect (2026-12-22).
    @Test func `the app is for iPhone only`() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "UIDeviceFamily") as? [Int] == [1])
    }

    /// Apple's privacy manifest: no tracking, no data collected (only Apple's iCloud and App Store), and the reason for
    /// the one required-reason API, UserDefaults.
    @Test func `the privacy manifest says no tracking, no data collected, and why UserDefaults is used`() throws {
        let url = try #require(
            Bundle.main.url(forResource: "PrivacyInfo", withExtension: "xcprivacy"),
            "InvoiceBird/Resources/PrivacyInfo.xcprivacy is missing from the app",
        )
        let manifest = try #require(NSDictionary(contentsOf: url) as? [String: Any])
        #expect(manifest["NSPrivacyTracking"] as? Bool == false)
        #expect((manifest["NSPrivacyTrackingDomains"] as? [String])?.isEmpty == true)
        #expect((manifest["NSPrivacyCollectedDataTypes"] as? [Any])?.isEmpty == true)
        let apis = manifest["NSPrivacyAccessedAPITypes"] as? [[String: Any]] ?? []
        let reasons = Dictionary(uniqueKeysWithValues: apis.compactMap { api in
            (api["NSPrivacyAccessedAPIType"] as? String)
                .map { ($0, api["NSPrivacyAccessedAPITypeReasons"] as? [String]) }
        })
        #expect(reasons == ["NSPrivacyAccessedAPICategoryUserDefaults": ["CA92.1"]])
    }

    /// Xcode Cloud clones without the gitignored generated project, then runs this script before archiving
    /// (docs/RELEASE_PROCESS.md).
    @Test func `clone script regenerates the project for Xcode Cloud`() throws {
        let scriptURL = RepoFile.root.appending(path: "ci_scripts/ci_post_clone.sh")
        #expect(
            FileManager.default.isExecutableFile(atPath: scriptURL.path()),
            "ci_scripts/ci_post_clone.sh must be executable so Xcode Cloud runs it",
        )
        let script = try RepoFile.text("ci_scripts/ci_post_clone.sh")
        #expect(script.contains("xcodegen generate"))
        #expect(script.contains("Configuration/Base.xcconfig"))
    }

    /// `.xcode-version` records the workflows' Xcode; Xcode Cloud reads each workflow's Environment setting, which
    /// `docs/RELEASE_PROCESS.md` sets to match.
    @Test func `recorded Xcode version is 27.3`() throws {
        let version = try RepoFile.text(".xcode-version").trimmingCharacters(in: .whitespacesAndNewlines)
        #expect(version == "27.3")
    }
}
