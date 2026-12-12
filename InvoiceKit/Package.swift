// swift-tools-version: 6.1
import PackageDescription

let package = Package(
    name: "InvoiceKit",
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
