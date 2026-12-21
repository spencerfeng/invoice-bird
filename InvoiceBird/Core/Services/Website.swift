import Foundation

/// The website's Support and Privacy pages, and Apple's standard licence as Premium's Terms of Use. Same addresses as
/// App Store Connect; the trailing slash spares a redirect.
enum Website {
    static let support = page("support")
    static let privacy = page("privacy")
    /// Apple's standard licence, which applies as Invoice Bird has no licence of its own in App Store Connect.
    static let termsOfUse = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!

    private static func page(_ name: String) -> URL {
        URL(string: "https://invoicebird.spencerfeng.com")!.appending(path: name, directoryHint: .isDirectory)
    }
}
