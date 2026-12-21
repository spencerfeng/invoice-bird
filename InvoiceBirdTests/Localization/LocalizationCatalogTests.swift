import Foundation
import Testing

/// Keeps each string catalog in step with the source (AGENTS.md, String catalog): every key the compiler extracts
/// into the Localizable table is in the catalog and not stale, and the file is stored as Xcode writes it. The app
/// has one catalog and the InvoiceKit package its own, for the wording it returns (tax step, rate errors, labels).
struct LocalizationCatalogTests {
    /// A catalog and where the build leaves the .stringsdata of the code it covers.
    struct Target: CustomTestStringConvertible, Sendable {
        let name: String
        let catalogPath: String
        /// The scheme's environment variable naming the folder to search (project.yml).
        let stringsDataVariable: String
        /// Only strings extracted from source files under this folder count, so the package's tests don't.
        let sourceFolder: String

        var testDescription: String {
            name
        }
    }

    static let targets = [
        Target(
            name: "app",
            catalogPath: "InvoiceBird/Resources/Localizable.xcstrings",
            stringsDataVariable: "LOCALIZATION_STRINGSDATA_DIR",
            sourceFolder: "InvoiceBird/",
        ),
        Target(
            name: "InvoiceKit",
            catalogPath: "InvoiceKit/Sources/InvoiceKit/Resources/Localizable.xcstrings",
            stringsDataVariable: "INVOICEKIT_STRINGSDATA_DIR",
            sourceFolder: "InvoiceKit/Sources/",
        ),
    ]

    /// Keys the compiler extracted from source files that still exist, read from the target's .stringsdata.
    private static func extractedKeys(_ target: Target) throws -> Set<String> {
        let directory = try #require(
            ProcessInfo.processInfo.environment[target.stringsDataVariable],
            "The test scheme sets \(target.stringsDataVariable) (project.yml)",
        )
        let sources = RepoFile.root.appending(path: target.sourceFolder).path(percentEncoded: false)
        let files = FileManager.default.enumerator(at: URL(filePath: directory), includingPropertiesForKeys: nil)?
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "stringsdata" } ?? []
        var keys = Set<String>()
        for file in files {
            let data = try JSONDecoder().decode(StringsData.self, from: Data(contentsOf: file))
            guard data.source.hasPrefix(sources), FileManager.default.fileExists(atPath: data.source) else { continue }
            keys.formUnion(data.tables["Localizable", default: []].map(\.key))
        }
        return keys
    }

    private static func catalog(_ target: Target) throws -> Catalog {
        try JSONDecoder().decode(
            Catalog.self,
            from: Data(contentsOf: RepoFile.root.appending(path: target.catalogPath)),
        )
    }

    @Test(arguments: targets)
    func `every string in the source is in the catalog`(_ target: Target) throws {
        let extracted = try Self.extractedKeys(target)
        try #require(!extracted.isEmpty, "The build extracted no Localizable strings; check SWIFT_EMIT_LOC_STRINGS")
        let missing = try extracted.subtracting(Self.catalog(target).strings.keys)
        #expect(missing.isEmpty, "Missing from the catalog: \(missing.sorted())")
    }

    @Test(arguments: targets)
    func `no string used in the source is marked stale`(_ target: Target) throws {
        let extracted = try Self.extractedKeys(target)
        try #require(!extracted.isEmpty, "The build extracted no Localizable strings; check SWIFT_EMIT_LOC_STRINGS")
        let stale = try Self.catalog(target).strings
            .filter { extracted.contains($0.key) && $0.value.extractionState == "stale" }
        #expect(stale.isEmpty, "Marked stale but used: \(stale.keys.sorted())")
    }

    @Test(arguments: targets)
    func `the catalog is stored as Xcode writes it, with no trailing newline`(_ target: Target) throws {
        let text = try RepoFile.text(target.catalogPath)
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
