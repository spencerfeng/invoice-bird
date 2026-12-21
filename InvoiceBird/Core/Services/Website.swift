import Foundation

/// Invoice Bird's website, whose Support and Privacy pages Settings opens. The same addresses are in App Store
/// Connect; the trailing slash spares a redirect.
enum Website {
    static let support = page("support")
    static let privacy = page("privacy")

    private static func page(_ name: String) -> URL {
        URL(string: "https://invoicebird.spencerfeng.com")!.appending(path: name, directoryHint: .isDirectory)
    }
}
