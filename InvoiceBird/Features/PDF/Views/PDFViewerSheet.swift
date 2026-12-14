import PDFKit
import SwiftUI

/// The full PDF, page by page, with Share (board InvoiceDetail: "Tap to preview the full PDF").
struct PDFViewerSheet: View {
    let pdf: RenderedPDF
    let title: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            PDFKitView(data: pdf.data)
                .ignoresSafeArea(edges: .bottom)
                .background(Theme.field)
                .navigationTitle(title)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Close", systemImage: "xmark", role: .cancel) { dismiss() }
                            .tint(.primary)
                    }
                    if let file = pdf.file {
                        ToolbarItem(placement: .primaryAction) {
                            ShareLink(item: file)
                        }
                    }
                }
        }
    }
}

/// PDFKit's viewer. It reloads only when given a different PDF, so scrolling and zoom survive SwiftUI updates.
private struct PDFKitView: UIViewRepresentable {
    let data: Data

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.displayMode = .singlePageContinuous
        view.backgroundColor = .clear
        show(in: view, context: context)
        return view
    }

    func updateUIView(_ view: PDFView, context: Context) {
        if context.coordinator.shown != data {
            show(in: view, context: context)
        }
    }

    private func show(in view: PDFView, context: Context) {
        view.document = PDFDocument(data: data)
        context.coordinator.shown = data
    }

    final class Coordinator {
        var shown: Data?
    }
}

#if DEBUG
    #Preview("PDF") {
        if let pdf = PreviewPDF.sample {
            PDFViewerSheet(pdf: pdf, title: "INV-0042")
        }
    }

    #Preview("PDF, dark") {
        if let pdf = PreviewPDF.sample {
            PDFViewerSheet(pdf: pdf, title: "INV-0042")
                .preferredColorScheme(.dark)
        }
    }
#endif
