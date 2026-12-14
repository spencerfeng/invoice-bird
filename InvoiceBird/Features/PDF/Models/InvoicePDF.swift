import CoreGraphics
import InvoiceKit
import SwiftUI

/// Draws an invoice's PDF (DESIGN.md, PDF): SwiftUI pages rendered with `ImageRenderer` into a PDF context, as
/// many pages as the lines need, text kept as text so the PDF is searchable.
enum InvoicePDF {
    @MainActor
    static func render(_ document: InvoiceDocument) -> Data {
        let pages = layout(document)
        let data = NSMutableData()
        var box = CGRect(origin: .zero, size: document.paperSize.points)
        guard
            let consumer = CGDataConsumer(data: data as CFMutableData),
            let context = CGContext(consumer: consumer, mediaBox: &box, nil)
        else { return Data() }
        for (index, lines) in pages.enumerated() {
            let page = InvoicePageView(document: document, lines: lines, number: index + 1, count: pages.count)
            let renderer = ImageRenderer(content: page)
            renderer.proposedSize = ProposedViewSize(document.paperSize.points)
            renderer.render { _, draw in
                context.beginPDFPage(nil)
                draw(context)
                context.endPDFPage()
            }
        }
        context.closePDF()
        return data as Data
    }

    /// Which lines go on which page: each line is measured as it will print, then InvoiceKit's page breaks
    /// decide, keeping the totals with the last lines.
    @MainActor
    static func layout(_ document: InvoiceDocument) -> [[InvoiceDocument.Line]] {
        let page = document.paperSize.points.height
        let width = document.paperSize.points.width
        func height(of view: some View) -> CGFloat {
            Self.height(of: view, width: width)
        }
        let pageNumber = height(of: Text(verbatim: "Page 1 of 2").font(PDFStyle.font(8)))
            + PDFStyle.Gap.pageNumber + PDFStyle.margin
        let tableHeading = height(of: LinesTable(document: document, lines: []))
        let firstTop = height(of: InvoicePDFHeader(document: document))
            + height(of: PartiesBlock(document: document).padding(.horizontal, PDFStyle.margin))
            + PDFStyle.Gap.parties + PDFStyle.Gap.firstLines
        let laterTop = PDFStyle.margin
        let ending = height(of: TotalsBlock(document: document).padding(.horizontal, PDFStyle.margin))
            + PDFStyle.Gap.totals
            + height(of: FooterBlock(document: document).padding(.horizontal, PDFStyle.margin))
        let rows = document.lines.map { height(of: LineRow(document: document, line: $0).padding(
            .horizontal,
            PDFStyle.margin,
        )) }
        let split = PageBreaks.split(
            lineHeights: rows.map(Double.init),
            firstPage: Double(page - firstTop - tableHeading - pageNumber),
            laterPages: Double(page - laterTop - tableHeading - pageNumber),
            totals: Double(ending),
        )
        return split.map { $0.map { document.lines[$0] } }
    }

    /// A view's height at the page's width, in points.
    @MainActor
    private static func height(of view: some View, width pageWidth: CGFloat) -> CGFloat {
        let width = view
            .font(PDFStyle.font(PDFStyle.body))
            .frame(width: pageWidth)
        let renderer = ImageRenderer(content: width.fixedSize(horizontal: false, vertical: true))
        var size = CGSize.zero
        renderer.render { measured, _ in size = measured }
        return size.height
    }
}
