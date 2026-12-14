import Foundation
@testable import Invoice_Bird
import PDFKit
import Testing
import UIKit

/// Reference images for the PDF's look (BUILD_PLAN, Phase 9): a page is drawn to a PNG and compared with the one
/// recorded in `__Snapshots__` beside this file. A missing reference is recorded and the test fails once, so it's
/// reviewed before it counts; set `RECORD_SNAPSHOTS=1` to re-record on purpose after a design change.
@MainActor
enum PDFSnapshot {
    /// How much may differ before it counts as a change: rendering noise, not design.
    static let tolerance = 0.002

    static func expectMatch(
        _ document: InvoiceDocument,
        named name: String,
        filePath: String = #filePath,
        sourceLocation: SourceLocation = #_sourceLocation,
    ) throws {
        let png = try #require(PDFSnapshotRaster.png(InvoicePDF.render(document)), sourceLocation: sourceLocation)

        let folder = URL(fileURLWithPath: filePath).deletingLastPathComponent().appending(path: "__Snapshots__")
        let reference = folder.appending(path: "\(name).png")
        let recording = ProcessInfo.processInfo.environment["RECORD_SNAPSHOTS"] == "1"
        guard !recording, let recorded = try? Data(contentsOf: reference) else {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try png.write(to: reference)
            Issue.record("Recorded \(name).png; check it by eye, then run again.", sourceLocation: sourceLocation)
            return
        }
        guard let difference = changedShare(png, recorded) else {
            Issue.record(
                """
                \(name).png can't be compared: the new image's size differs from the reference. \
                Re-record with RECORD_SNAPSHOTS=1 if the change is meant.
                """,
                sourceLocation: sourceLocation,
            )
            return
        }
        #expect(
            difference <= tolerance,
            "\(name) differs from its reference in \(difference * 100)% of pixels",
            sourceLocation: sourceLocation,
        )
    }

    /// The share of pixels that differ noticeably (more than 16 of 255 in any channel), or nil if the images
    /// can't be compared (different sizes, unreadable).
    static func changedShare(_ first: Data, _ second: Data) -> Double? {
        guard
            let one = pixels(first), let two = pixels(second), one.count == two.count,
            !one.isEmpty else { return nil }
        var changed = 0
        for index in stride(from: 0, to: one.count, by: 4) {
            let moved = (0 ..< 3).contains { abs(Int(one[index + $0]) - Int(two[index + $0])) > 16 }
            if moved {
                changed += 1
            }
        }
        return Double(changed) / Double(one.count / 4)
    }

    /// RGBA bytes, drawn into a known format so both images compare like for like.
    private static func pixels(_ png: Data) -> [UInt8]? {
        guard let image = UIImage(data: png)?.cgImage else { return nil }
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard
                let context = CGContext(
                    data: buffer.baseAddress,
                    width: image.width,
                    height: image.height,
                    bitsPerComponent: 8,
                    bytesPerRow: image.width * 4,
                    space: CGColorSpaceCreateDeviceRGB(),
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
                ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        return drawn ? bytes : nil
    }
}

/// Logos drawn for the snapshots: a wide one and a square one.
enum TestLogo {
    static var wide: Data {
        draw(CGSize(width: 480, height: 120), text: "FENG DESIGN")
    }

    static var square: Data {
        draw(CGSize(width: 240, height: 240), text: "FD")
    }

    private static func draw(_ size: CGSize, text: String) -> Data {
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor(red: 0.06, green: 0.46, blue: 0.43, alpha: 1).setFill()
            context.fill(CGRect(x: 0, y: 0, width: size.height, height: size.height))
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: size.height * 0.36, weight: .heavy),
                .foregroundColor: UIColor.black,
            ]
            (text as NSString).draw(at: CGPoint(x: size.height * 1.1, y: size.height * 0.3), withAttributes: attributes)
        }
        return image.pngData() ?? Data()
    }
}

/// A PDF's first page as a PNG, 600 points wide at 2× whatever the simulator's screen, so references compare.
enum PDFSnapshotRaster {
    static func png(_ pdfData: Data) -> Data? {
        guard let page = PDFDocument(data: pdfData)?.page(at: 0) else { return nil }
        let bounds = page.bounds(for: .mediaBox)
        let scale = 600 / bounds.width
        let format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = true
        let size = CGSize(width: 600, height: (bounds.height * scale).rounded())
        return UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            UIColor.white.setFill()
            context.fill(CGRect(origin: .zero, size: size))
            context.cgContext.translateBy(x: 0, y: size.height)
            context.cgContext.scaleBy(x: scale, y: -scale)
            page.draw(with: .mediaBox, to: context.cgContext)
        }
    }
}
