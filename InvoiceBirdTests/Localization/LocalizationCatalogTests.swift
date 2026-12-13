import Foundation
import Testing

/// Keeps the string catalog in step with the source (AGENTS.md, String catalog): every key the compiler extracts
/// into the Localizable table is in the catalog and not stale, and the file is stored as Xcode writes it.
struct LocalizationCatalogTests {
    private static let catalogPath = "InvoiceBird/Resources/Localizable.xcstrings"

    /// Keys the compiler extracted from source files that still exist, read from the app target's .stringsdata.
    private static func extractedKeys() throws -> Set<String> {
        let directory = try #require(
            ProcessInfo.processInfo.environment["LOCALIZATION_STRINGSDATA_DIR"],
            "The test scheme sets LOCALIZATION_STRINGSDATA_DIR (project.yml)",
        )
        let files = FileManager.default.enumerator(at: URL(filePath: directory), includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "stringsdata" } ?? []
        var keys = Set<String>()
        for file in files {
            let data = try JSONDecoder().decode(StringsData.self, from: Data(contentsOf: file))
            guard FileManager.default.fileExists(atPath: data.source) else { continue }
            keys.formUnion(data.tables["Localizable", default: []].map(\.key))
        }
        return keys
    }

    private static func catalog() throws -> Catalog {
        try JSONDecoder().decode(Catalog.self, from: Data(contentsOf: RepoFile.root.appending(path: catalogPath)))
    }

    @Test func `every string in the source is in the catalog`() throws {
        let extracted = try Self.extractedKeys()
        try #require(!extracted.isEmpty, "The build extracted no Localizable strings; check SWIFT_EMIT_LOC_STRINGS")
        let missing = try extracted.subtracting(Self.catalog().strings.keys)
        #expect(missing.isEmpty, "Missing from the catalog: \(missing.sorted())")
    }

    @Test func `no string used in the source is marked stale`() throws {
        let extracted = try Self.extractedKeys()
        try #require(!extracted.isEmpty, "The build extracted no Localizable strings; check SWIFT_EMIT_LOC_STRINGS")
        let stale = try Self.catalog().strings
            .filter { extracted.contains($0.key) && $0.value.extractionState == "stale" }
        #expect(stale.isEmpty, "Marked stale but used: \(stale.keys.sorted())")
    }

    @Test func `the catalog is stored as Xcode writes it, with no trailing newline`() throws {
        let text = try RepoFile.text(Self.catalogPath)
        #expect(!text.hasSuffix("\n"))
    }
}

private struct StringsData: Decodable {
    struct Entry: Decodable {
        let key: String
    }

    let source: String
    let tables: [String: [Entry]]
}

private struct Catalog: Decodable {
    struct Entry: Decodable {
        let extractionState: String?
    }

    let strings: [String: Entry]
}
