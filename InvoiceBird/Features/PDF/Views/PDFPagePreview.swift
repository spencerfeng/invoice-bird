import SwiftUI

/// A PDF page as a small paper sheet: white, slightly rounded, with a soft shadow, `width` points wide and as tall
/// as the page's own shape (A4 or Letter), so it's never padded with white. Blank while the page is drawn.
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
