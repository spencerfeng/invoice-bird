import Testing

/// The project has no UI tests and must not gain any (Spencer, 2026-12-12).
struct NoUITestsTests {
    @Test func `project declares no UI test target`() throws {
        let lines = try RepoFile.meaningfulLines("project.yml")
        #expect(!lines.contains { $0.contains("bundle.ui-testing") })
    }
}
