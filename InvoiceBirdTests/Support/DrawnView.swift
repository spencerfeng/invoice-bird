import SwiftUI
import Testing
import UIKit

/// A view drawn to pixels, for tests of what's on screen. Text fields come out as placeholder boxes of the right size.
@MainActor
struct DrawnView {
    /// The pixels, top to bottom, each line left to right.
    let lines: [[RGB]]
    let scale: CGFloat

    init(
        _ view: some View,
        on ground: Color = .white,
        size: DynamicTypeSize = .large,
        scheme: ColorScheme = .light,
        scale: CGFloat = 3,
    ) throws {
        let renderer = ImageRenderer(
            content: view
                .background(ground)
                .environment(\.dynamicTypeSize, size)
                .environment(\.colorScheme, scheme)
        )
        renderer.scale = scale
        self.scale = scale
        lines = try Self.pixels(of: #require(renderer.cgImage))
    }

    /// The columns with a pixel that matches, left to right.
    func columns(where matches: (RGB) -> Bool) -> [Int] {
        (lines.first ?? []).indices.filter { column in lines.contains { matches($0[column]) } }
    }

    private static func pixels(of image: CGImage) throws -> [[RGB]] {
        let sRGB = try #require(CGColorSpace(name: CGColorSpace.sRGB))
        var bytes = [UInt8](repeating: 0, count: image.width * image.height * 4)
        try bytes.withUnsafeMutableBytes { buffer in
            let context = try #require(CGContext(
                data: buffer.baseAddress,
                width: image.width,
                height: image.height,
                bitsPerComponent: 8,
                bytesPerRow: image.width * 4,
                space: sRGB,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue,
            ))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        return (0 ..< image.height).map { y in
            (0 ..< image.width).map { x in
                let start = (y * image.width + x) * 4
                return RGB(red: Int(bytes[start]), green: Int(bytes[start + 1]), blue: Int(bytes[start + 2]))
            }
        }
    }
}

/// A pixel's colour, 0 to 255 in each channel.
struct RGB: Equatable {
    static let white = RGB(red: 255, green: 255, blue: 255)

    let red: Int
    let green: Int
    let blue: Int

    /// Close enough to be the same colour, allowing for rounding in the drawing.
    func isNear(_ other: RGB, within tolerance: Int = 6) -> Bool {
        max(abs(red - other.red), abs(green - other.green), abs(blue - other.blue)) <= tolerance
    }
}

extension RGB {
    /// A catalog colour as the screen draws it in light or dark mode.
    init(_ resource: ColorResource, in scheme: ColorScheme = .light) throws {
        let hex = UIColor(resource: resource).hex(in: scheme == .dark ? .dark : .light)
        let value = try #require(Int(hex.dropFirst(), radix: 16))
        self.init(red: value >> 16, green: value >> 8 & 0xFF, blue: value & 0xFF)
    }
}
