import Foundation

/// Reads repository files for configuration tests, via `#filePath`. Works only because the Simulator shares the Mac's
/// file system; not on a device.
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
