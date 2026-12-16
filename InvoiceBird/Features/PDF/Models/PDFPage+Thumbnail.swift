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
}
