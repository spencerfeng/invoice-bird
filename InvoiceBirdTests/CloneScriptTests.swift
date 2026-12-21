import Foundation
import Testing

/// The Xcode Cloud clone script sets the version the archive ships. See docs/RELEASE_PROCESS.md.
struct CloneScriptTests {
    @Test func `release branch writes its version into Base xcconfig`() throws {
        let result = try CloneScriptRunner.run(branch: "release/1.2.3")
        #expect(result.status == 0, "\(result.output)")
        #expect(result.marketingVersion == "1.2.3")
    }

    @Test func `release tag writes its version into Base xcconfig`() throws {
        let result = try CloneScriptRunner.run(tag: "v1.2.3")
        #expect(result.status == 0, "\(result.output)")
        #expect(result.marketingVersion == "1.2.3")
    }

    @Test func `resubmission tag keeps the same three-part version`() throws {
        let result = try CloneScriptRunner.run(tag: "v1.2.3-2")
        #expect(result.status == 0, "\(result.output)")
        #expect(result.marketingVersion == "1.2.3")
    }

    @Test func `two-part release branch fails`() throws {
        let result = try CloneScriptRunner.run(branch: "release/1.2")
        #expect(result.status != 0, "\(result.output)")
        #expect(result.output.contains("three parts"))
        #expect(result.marketingVersion == "1.0.0")
    }

    @Test func `main leaves the committed version alone`() throws {
        let result = try CloneScriptRunner.run(branch: "main")
        #expect(result.status == 0, "\(result.output)")
        #expect(result.marketingVersion == "1.0.0")
    }

    @Test func `missing MARKETING_VERSION line fails the clone script`() throws {
        let result = try CloneScriptRunner.run(
            branch: "release/9.9.9",
            xcconfig: "CURRENT_PROJECT_VERSION = 1\n",
        )
        #expect(result.status != 0, "\(result.output)")
        #expect(result.output.contains("MARKETING_VERSION"))
        #expect(result.marketingVersion == nil)
    }
}
