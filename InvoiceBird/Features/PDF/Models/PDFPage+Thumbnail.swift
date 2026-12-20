import PDFKit
import UIKit

extension PDFPage {
    /// The page drawn `width` points wide at its own shape. A thumbnail asked for in another shape is padded
    /// with white, which showed as a white line along the preview's edge.
    func thumbnail(width: CGFloat) -> UIImage {
        let bounds = bounds(for: .mediaBox)
        let height = bounds.width > 0 ? (width * bounds.height / bounds.width).rounded() : width
        return thumbnail(of: CGSize(width: width, height: height), for: .mediaBox)
    }

    /// The page `width` points wide for a screen of `scale` pixels to the point, so it's sharp at that size.
    func thumbnail(width: CGFloat, scale: CGFloat) -> UIImage {
        let pixels = thumbnail(width: (width * scale).rounded())
        guard let image = pixels.cgImage else { return pixels }
        return UIImage(cgImage: image, scale: scale, orientation: .up)
    }
}
