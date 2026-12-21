import SwiftUI

/// A PDF page as a small paper sheet (white, rounded, soft shadow), `width` wide at the page's own shape, so never
/// padded. Blank while drawing.
struct PDFPagePreview: View {
    let image: UIImage?
    let width: CGFloat
    /// Width over height while there's no image yet; A4's.
    var placeholderShape: CGFloat = 595.28 / 841.89

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
            } else {
                Color.white.aspectRatio(placeholderShape, contentMode: .fit)
            }
        }
        .frame(width: width)
        .background(.white)
        .clipShape(.rect(cornerRadius: 3))
        .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
    }
}
