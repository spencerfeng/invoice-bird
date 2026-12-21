// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "InvoiceKit",
    // The wording InvoiceKit returns (tax step, rate errors, labels) is in its own string catalog, in English.
    defaultLocalization: "en",
    platforms: [
        .iOS("27.0"),
        .macOS(.v15),
    ],
    products: [
        .library(name: "InvoiceKit", targets: ["InvoiceKit"])
    ],
    targets: [
        .target(name: "InvoiceKit"),
        .testTarget(name: "InvoiceKitTests", dependencies: ["InvoiceKit"]),
    ],
)
