import Foundation
import ImageIO
@testable import Invoice_Bird
import Testing
import UIKit
import UniformTypeIdentifiers

/// Adjust logo's processing (DESIGN.md › Adjust logo): crop, Remove background, Auto trim. Images are drawn here.
@MainActor
struct LogoProcessorTests {
    /// A `size` image filled with `background` (nil: transparent) and a `block` rectangle in `colour`.
    private func image(
        _ size: CGSize,
        background: UIColor?,
        block: CGRect,
        colour: UIColor = .systemRed,
    ) -> Data {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        return UIGraphicsImageRenderer(size: size, format: format).pngData { context in
            if let background {
                background.setFill()
                context.fill(CGRect(origin: .zero, size: size))
            }
            colour.setFill()
            context.fill(block)
        }
    }

    private func pixelSize(_ data: Data) throws -> CGSize {
        let image = try #require(UIImage(data: data)?.cgImage)
        return CGSize(width: image.width, height: image.height)
    }

    private func alpha(_ data: Data, at point: CGPoint) throws -> UInt8 {
        let image = try #require(UIImage(data: data)?.cgImage)
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try #require(CGContext(
            data: &pixel,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
        ))
        context.draw(
            image,
            in: CGRect(
                x: -point.x,
                y: point.y - CGFloat(image.height) + 1,
                width: CGFloat(image.width),
                height: CGFloat(image.height),
            ),
        )
        return pixel[3]
    }

    @Test func `the crop is kept as a share of the original, so it reopens where it was left`() throws {
        let original = image(
            CGSize(width: 400, height: 200),
            background: .white,
            block: CGRect(x: 0, y: 0, width: 400, height: 200),
        )
        let edit = LogoEdit(
            crop: LogoCrop(x: 0.25, y: 0, width: 0.5, height: 1),
            removesBackground: false,
            autoTrims: false,
        )

        let processed = try LogoProcessor.process(original, edit: edit)
        #expect(try pixelSize(processed) == CGSize(width: 200, height: 200))
        #expect(LogoEdit.initial.crop == LogoCrop(x: 0, y: 0, width: 1, height: 1))
        #expect(LogoEdit.initial.removesBackground && LogoEdit.initial.autoTrims)
    }

    @Test func `auto trim removes transparent margins and margins of one plain colour`() throws {
        let transparent = image(
            CGSize(width: 300, height: 200),
            background: nil,
            block: CGRect(x: 100, y: 50, width: 100, height: 50),
        )
        let white = image(
            CGSize(width: 300, height: 200),
            background: .white,
            block: CGRect(x: 20, y: 30, width: 120, height: 60),
        )
        let trim = LogoEdit(crop: LogoEdit.initial.crop, removesBackground: false, autoTrims: true)

        #expect(try pixelSize(LogoProcessor.process(transparent, edit: trim)) == CGSize(width: 100, height: 50))
        #expect(try pixelSize(LogoProcessor.process(white, edit: trim)) == CGSize(width: 120, height: 60))
    }

    @Test func `removing the background clears a plain background and keeps the logo`() throws {
        let white = image(
            CGSize(width: 300, height: 200),
            background: .white,
            block: CGRect(x: 100, y: 50, width: 100, height: 100),
        )
        let remove = LogoEdit(crop: LogoEdit.initial.crop, removesBackground: true, autoTrims: false)

        let processed = try LogoProcessor.process(white, edit: remove)
        #expect(try alpha(processed, at: CGPoint(x: 5, y: 5)) == 0)
        #expect(try alpha(processed, at: CGPoint(x: 150, y: 100)) == 255)
    }

    @Test func `the background is cleared only where it touches the edge, so white lettering stays`() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let lettered = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 200), format: format)
            .pngData { context in
                UIColor.white.setFill()
                context.fill(CGRect(x: 0, y: 0, width: 300, height: 200))
                UIColor.black.setFill()
                context.fill(CGRect(x: 50, y: 50, width: 200, height: 100))
                UIColor.white.setFill()
                context.fill(CGRect(x: 120, y: 80, width: 60, height: 40))
            }
        let remove = LogoEdit(crop: LogoEdit.initial.crop, removesBackground: true, autoTrims: false)

        let processed = try LogoProcessor.process(lettered, edit: remove)
        #expect(try alpha(processed, at: CGPoint(x: 5, y: 5)) == 0)
        #expect(try alpha(processed, at: CGPoint(x: 150, y: 100)) == 255, "white inside the logo is kept")
    }

    @Test func `a photo goes to the subject finder, a plain background never does`() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 120, height: 80), format: format).pngData { context in
            for x in stride(from: 0, to: 120, by: 6) {
                UIColor(hue: CGFloat(x) / 120, saturation: 0.6, brightness: 0.8, alpha: 1).setFill()
                context.fill(CGRect(x: x, y: 0, width: 6, height: 80))
            }
        }
        let plain = image(
            CGSize(width: 120, height: 80),
            background: .white,
            block: CGRect(x: 40, y: 20, width: 40, height: 40),
        )
        let remove = LogoEdit(crop: LogoEdit.initial.crop, removesBackground: true, autoTrims: false)
        var asked = 0
        let finder: (Pixels) -> Pixels? = { pixels in
            asked += 1
            return pixels.cropped(to: LogoCrop(x: 0, y: 0, width: 0.5, height: 0.5))
        }

        let lifted = try LogoProcessor.process(photo, edit: remove, findSubject: finder)
        #expect(asked == 1)
        #expect(try pixelSize(lifted) == CGSize(width: 60, height: 40), "the subject finder's result is used")

        _ = try LogoProcessor.process(plain, edit: remove, findSubject: finder)
        #expect(asked == 1)
    }

    @Test func `a picked image comes in at most 2400 pixels, and the printed logo at most 1200`() throws {
        let big = image(
            CGSize(width: 3000, height: 1500),
            background: .white,
            block: CGRect(x: 0, y: 0, width: 3000, height: 1500),
        )
        let imported = try LogoProcessor.importImage(big)
        #expect(try pixelSize(imported) == CGSize(width: 2400, height: 1200))

        let keep = LogoEdit(crop: LogoEdit.initial.crop, removesBackground: false, autoTrims: false)
        #expect(try pixelSize(LogoProcessor.process(imported, edit: keep)) == CGSize(width: 1200, height: 600))
    }

    @Test func `the background's edge fades instead of leaving a halo`() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let ringed = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100), format: format).pngData { context in
            UIColor.white.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 100, height: 100))
            UIColor(white: 0.88, alpha: 1).setFill() // a near-white anti-aliased edge
            context.fill(CGRect(x: 30, y: 30, width: 40, height: 40))
            UIColor.black.setFill()
            context.fill(CGRect(x: 31, y: 31, width: 38, height: 38))
        }
        let remove = LogoEdit(crop: LogoEdit.initial.crop, removesBackground: true, autoTrims: false)
        let processed = try LogoProcessor.process(ringed, edit: remove)

        let edge = try alpha(processed, at: CGPoint(x: 30, y: 50))
        #expect(edge > 0 && edge < 255, "partly transparent, not a hard halo")
        #expect(try alpha(processed, at: CGPoint(x: 50, y: 50)) == 255)
    }

    @Test func `a rotated photo comes in upright`() throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let wide = UIGraphicsImageRenderer(size: CGSize(width: 300, height: 100), format: format).image { context in
            UIColor.systemBlue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 300, height: 100))
        }
        let jpeg = NSMutableData()
        let destination = try #require(CGImageDestinationCreateWithData(
            jpeg,
            UTType.jpeg.identifier as CFString,
            1,
            nil,
        ))
        // Orientation 6: the camera was turned, so the photo shows 90° clockwise.
        try CGImageDestinationAddImage(
            destination,
            #require(wide.cgImage),
            [kCGImagePropertyOrientation: 6] as CFDictionary,
        )
        #expect(CGImageDestinationFinalize(destination))

        #expect(try pixelSize(LogoProcessor.importImage(jpeg as Data)) == CGSize(width: 100, height: 300))
    }
}
