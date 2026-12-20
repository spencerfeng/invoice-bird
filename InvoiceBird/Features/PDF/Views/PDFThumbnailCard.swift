import SwiftUI

/// The detail's preview: the PDF's first page on the grey card, tap for the full PDF.
struct PDFThumbnailCard: View {
    let firstPage: UIImage?
    let caption: String
    /// The page's width: larger beside the summary on the iPhone Duo's inner screen.
    var pageWidth: CGFloat = InvoiceDetailLayout.pageWidth
    /// Between the page and the card's edges.
    static let pagePadding: CGFloat = 18
    let onTap: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Button(action: onTap) {
                PDFPagePreview(image: firstPage, width: pageWidth)
                    .padding(Self.pagePadding)
                    .frame(maxWidth: .infinity)
                    .background(Theme.field, in: .rect(cornerRadius: 18))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Open the full PDF"))
            Text(verbatim: caption)
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
    }
}

#if DEBUG
    #Preview("Preview card") {
        PDFThumbnailCard(
            firstPage: PreviewPDF.sample?.firstPage,
            caption: "Tap to preview the full PDF · A4 · 1 page",
        ) {}
            .padding()
            .background(Theme.background)
    }

    #Preview("Preview card, dark") {
        PDFThumbnailCard(
            firstPage: PreviewPDF.sample?.firstPage,
            caption: "Tap to preview the full PDF · A4 · 1 page",
        ) {}
            .padding()
            .background(Theme.background)
            .preferredColorScheme(.dark)
    }
#endif
