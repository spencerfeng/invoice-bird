import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

/// How a logo is adjusted (DESIGN.md › Adjust logo): the crop as a share of the original image, so it can be
/// adjusted again later, and the two switches, both on to start.
struct LogoEdit: Equatable {
    var crop: LogoCrop
    var removesBackground: Bool
    var autoTrims: Bool

    static let initial = LogoEdit(
        crop: LogoCrop(x: 0, y: 0, width: 1, height: 1),
        removesBackground: true,
        autoTrims: true,
    )

    /// Where a new logo, and Reset, start: both switches on with Premium; on the free plan Remove background off.
    static func starting(isPremium: Bool) -> LogoEdit {
        var edit = LogoEdit.initial
        edit.removesBackground = isPremium
        return edit
    }
}

/// Makes the logo the PDF prints from the original: crop, then Remove background (a plain background keyed
/// out by its colour; a photo's subject found with Vision), then Auto trim (plain or transparent margins), then
/// scaled to at most 1200 pixels. Everything runs on the device.
enum LogoProcessor {
    enum LogoError: Error {
        case unreadable
    }

    static let maxSide = 1200
    /// A picked image is kept at most this size: sharp at any print size, and small to store and work on.
    static let importSide = 2400

    /// A picked image, upright and at most 2400 pixels, read straight from the file so a 48 MP photo is never
    /// opened at full size.
    static func importImage(_ data: Data) throws -> Data {
        guard
            let source = CGImageSourceCreateWithData(data as CFData, nil),
            let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: importSide,
            ] as CFDictionary),
            let pixels = Pixels(image),
            let png = pixels.png
        else { throw LogoError.unreadable }
        return png
    }

    /// `findSubject` lifts a photo's subject; Vision's foreground mask, or a stand-in in tests.
    static func process(
        _ original: Data,
        edit: LogoEdit,
        findSubject: (Pixels) -> Pixels? = liftSubject,
    ) throws -> Data {
        var image = try Pixels(decoding: original).cropped(to: edit.crop)
        if edit.removesBackground {
            if image.isPlainAtEdges {
                image.clearBackground()
            } else if let masked = findSubject(image) {
                image = masked
            }
        }
        if edit.autoTrims {
            image = image.trimmed()
        }
        guard let png = image.scaled(toFit: maxSide).png else { throw LogoError.unreadable }
        return png
    }

    /// Made once: a Core Image context is costly to create.
    private nonisolated(unsafe) static let ciContext = CIContext()

    /// The photo's subject on transparency (Vision's foreground mask), or nil if Vision finds none.
    static func liftSubject(_ image: Pixels) -> Pixels? {
        guard let cgImage = image.cgImage else { return nil }
        let request = VNGenerateForegroundInstanceMaskRequest()
        let handler = VNImageRequestHandler(cgImage: cgImage)
        guard
            (try? handler.perform([request])) != nil,
            let observation = request.results?.first,
            let buffer = try? observation.generateMaskedImage(
                ofInstances: observation.allInstances,
                from: handler,
                croppedToInstancesExtent: false,
            )
        else { return nil }
        let ciImage = CIImage(cvPixelBuffer: buffer)
        guard let masked = ciContext.createCGImage(ciImage, from: ciImage.extent) else { return nil }
        return Pixels(masked)
    }
}

/// One pixel's channels, 0 to 255 (premultiplied).
struct RGBA {
    var red: Int
    var green: Int
    var blue: Int
    var alpha: Int
}

/// An image as 8-bit RGBA (premultiplied), top row first, for the pixel work.
struct Pixels {
    let width: Int
    let height: Int
    var bytes: [UInt8]

    init?(_ image: CGImage) {
        width = image.width
        height = image.height
        bytes = [UInt8](repeating: 0, count: width * height * 4)
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = Self.context(buffer.baseAddress, width: width, height: height) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        if !drawn {
            return nil
        }
    }

    /// Decodes upright (the photo's orientation applied), so the crop matches what the user saw.
    init(decoding data: Data) throws {
        guard
            let source = CGImageSourceCreateWithData(data as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
            let width = properties[kCGImagePropertyPixelWidth] as? Int,
            let height = properties[kCGImagePropertyPixelHeight] as? Int,
            let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: max(width, height),
            ] as CFDictionary),
            let pixels = Pixels(image)
        else { throw LogoProcessor.LogoError.unreadable }
        self = pixels
    }

    private init(width: Int, height: Int, bytes: [UInt8]) {
        self.width = width
        self.height = height
        self.bytes = bytes
    }

    private static func context(_ data: UnsafeMutableRawPointer?, width: Int, height: Int) -> CGContext? {
        CGContext(
            data: data,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
        )
    }

    var cgImage: CGImage? {
        var copy = bytes
        return copy.withUnsafeMutableBytes { buffer in
            Self.context(buffer.baseAddress, width: width, height: height)?.makeImage()
        }
    }

    var png: Data? {
        guard let cgImage else { return nil }
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil)
        else { return nil }
        CGImageDestinationAddImage(destination, cgImage, nil)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    // MARK: Pixels

    private func pixel(_ x: Int, _ y: Int) -> RGBA {
        let index = (y * width + x) * 4
        return RGBA(
            red: Int(bytes[index]),
            green: Int(bytes[index + 1]),
            blue: Int(bytes[index + 2]),
            alpha: Int(bytes[index + 3]),
        )
    }

    /// Every pixel along the four edges.
    private var edgePixels: [RGBA] {
        guard width > 0, height > 0 else { return [] }
        var points: [(Int, Int)] = []
        for x in 0 ..< width {
            points.append((x, 0))
            points.append((x, height - 1))
        }
        for y in 0 ..< height {
            points.append((0, y))
            points.append((width - 1, y))
        }
        return points.map { pixel($0.0, $0.1) }
    }

    /// The edges' average colour.
    var edgeColour: RGBA {
        let edges = edgePixels
        guard !edges.isEmpty else { return RGBA(red: 0, green: 0, blue: 0, alpha: 0) }
        let count = edges.count
        return RGBA(
            red: edges.map(\.red).reduce(0, +) / count,
            green: edges.map(\.green).reduce(0, +) / count,
            blue: edges.map(\.blue).reduce(0, +) / count,
            alpha: edges.map(\.alpha).reduce(0, +) / count,
        )
    }

    /// How far a pixel is from a colour; transparent pixels match each other whatever their colour.
    private static func distance(
        _ one: RGBA,
        _ two: RGBA,
    ) -> Int {
        if one.alpha < 16, two.alpha < 16 {
            return 0
        }
        return max(
            abs(one.red - two.red),
            abs(one.green - two.green),
            abs(one.blue - two.blue),
            abs(one.alpha - two.alpha),
        )
    }

    /// Close enough to count as the same colour: scanner and JPEG noise, not a different colour.
    private static let tolerance = 24

    /// Whether nearly every edge pixel is the edges' own colour.
    var isPlainAtEdges: Bool {
        let colour = edgeColour
        let edges = edgePixels
        let matching = edges.filter { Self.distance($0, colour) <= Self.tolerance }.count
        return !edges.isEmpty && Double(matching) / Double(edges.count) >= 0.97
    }

    // MARK: Steps

    func cropped(to crop: LogoCrop) -> Pixels {
        let left = max(0, min(width - 1, Int((crop.x * Double(width)).rounded())))
        let top = max(0, min(height - 1, Int((crop.y * Double(height)).rounded())))
        let cropWidth = max(1, min(width - left, Int((crop.width * Double(width)).rounded())))
        let cropHeight = max(1, min(height - top, Int((crop.height * Double(height)).rounded())))
        return region(x: left, y: top, width: cropWidth, height: cropHeight)
    }

    private func region(x left: Int, y top: Int, width newWidth: Int, height newHeight: Int) -> Pixels {
        var out = [UInt8](repeating: 0, count: newWidth * newHeight * 4)
        for row in 0 ..< newHeight {
            let from = ((top + row) * width + left) * 4
            let to = row * newWidth * 4
            out.replaceSubrange(to ..< to + newWidth * 4, with: bytes[from ..< from + newWidth * 4])
        }
        return Pixels(width: newWidth, height: newHeight, bytes: out)
    }

    /// Clears the plain background: pixels of the edges' colour that connect to an edge, so the same colour
    /// inside the logo (white lettering on a white page) stays. Pixels just past the background fade out
    /// rather than leave a hard halo.
    mutating func clearBackground() {
        let colour = edgeColour
        var cleared = [Bool](repeating: false, count: width * height)
        var queue: [Int] = []
        func visit(_ x: Int, _ y: Int) {
            let index = y * width + x
            guard !cleared[index], Self.distance(pixel(x, y), colour) <= Self.tolerance else { return }
            cleared[index] = true
            queue.append(index)
        }
        for x in 0 ..< width {
            visit(x, 0)
            visit(x, height - 1)
        }
        for y in 0 ..< height {
            visit(0, y)
            visit(width - 1, y)
        }
        while let index = queue.popLast() {
            forEachNeighbour(of: index, visit)
        }
        fade(cleared, from: colour)
    }

    /// Clears the cleared pixels, and fades the ones next to them by how close they are to the background.
    private mutating func fade(_ cleared: [Bool], from colour: RGBA) {
        var faded = bytes
        for y in 0 ..< height {
            for x in 0 ..< width {
                let index = y * width + x
                let share: Double = if cleared[index] {
                    0
                } else if touchesCleared(x, y, cleared) {
                    Double(Self.distance(pixel(x, y), colour) - Self.tolerance) / Double(2 * Self.tolerance)
                } else {
                    1
                }
                guard share < 1 else { continue }
                for channel in 0 ..< 4 {
                    faded[index * 4 + channel] = UInt8(Double(bytes[index * 4 + channel]) * max(0, share))
                }
            }
        }
        bytes = faded
    }

    /// The pixels left, right, above and below, those inside the image.
    private func forEachNeighbour(of index: Int, _ body: (Int, Int) -> Void) {
        let x = index % width, y = index / width
        if x > 0 {
            body(x - 1, y)
        }
        if x < width - 1 {
            body(x + 1, y)
        }
        if y > 0 {
            body(x, y - 1)
        }
        if y < height - 1 {
            body(x, y + 1)
        }
    }

    private func touchesCleared(_ x: Int, _ y: Int, _ cleared: [Bool]) -> Bool {
        (x > 0 && cleared[y * width + x - 1]) || (x < width - 1 && cleared[y * width + x + 1])
            || (y > 0 && cleared[(y - 1) * width + x]) || (y < height - 1 && cleared[(y + 1) * width + x])
    }

    /// Cut to the smallest box holding everything that isn't the edges' plain colour (or transparent).
    func trimmed() -> Pixels {
        guard isPlainAtEdges else { return self }
        let colour = edgeColour
        var minX = width, minY = height, maxX = -1, maxY = -1
        for y in 0 ..< height {
            for x in 0 ..< width where Self.distance(pixel(x, y), colour) > Self.tolerance {
                minX = min(minX, x)
                maxX = max(maxX, x)
                minY = min(minY, y)
                maxY = max(maxY, y)
            }
        }
        guard maxX >= minX, maxY >= minY else { return self }
        return region(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)
    }

    /// Scaled down so the longer side is at most `maxSide`; smaller images stay as they are.
    func scaled(toFit maxSide: Int) -> Pixels {
        let longest = max(width, height)
        guard longest > maxSide, let image = cgImage else { return self }
        let scale = Double(maxSide) / Double(longest)
        let newWidth = max(1, Int(Double(width) * scale))
        let newHeight = max(1, Int(Double(height) * scale))
        var out = [UInt8](repeating: 0, count: newWidth * newHeight * 4)
        let drawn = out.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = Self.context(buffer.baseAddress, width: newWidth, height: newHeight)
            else { return false }
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: newWidth, height: newHeight))
            return true
        }
        return drawn ? Pixels(width: newWidth, height: newHeight, bytes: out) : self
    }
}
