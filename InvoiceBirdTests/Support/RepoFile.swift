import Foundation

/// Reads files from the repository checkout, for tests that guard project configuration.
///
/// The path comes from `#filePath`, which works because the iOS Simulator shares the Mac's file system.
/// These tests would not find the files on a physical device; they are only run in the simulator.
enum RepoFile {
    static let root = URL(filePath: #filePath)
        .deletingLastPathComponent() // Support
        .deletingLastPathComponent() // InvoiceBirdTests
        .deletingLastPathComponent()

    static func text(_ relativePath: String) throws -> String {
        try String(contentsOf: root.appending(path: relativePath), encoding: .utf8)
    }

    /// The file's lines with `#` and `//` comments and surrounding whitespace removed, blank lines dropped.
    static func meaningfulLines(_ relativePath: String) throws -> [String] {
        try text(relativePath)
            .split(separator: "\n")
            .map { line in
                var line = Substring(line)
                if let comment = line.range(of: " #") ?? line.range(of: "//") {
                    line = line[..<comment.lowerBound]
                }
                return line.trimmingCharacters(in: .whitespaces)
            }
            .filter { !$0.isEmpty && !$0.hasPrefix("#") }
    }
}
