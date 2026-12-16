import SwiftUI

/// The detail's preview: the PDF's first page on the grey card, tap for the full PDF.
struct PDFThumbnailCard: View {
    let firstPage: UIImage?
    let caption: String
    let onTap: () -> Void

    var body: some View {
        VStack(spacing: 8) {
            Button(action: onTap) {
                PDFPagePreview(image: firstPage, width: 210)
                    .padding(18)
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
