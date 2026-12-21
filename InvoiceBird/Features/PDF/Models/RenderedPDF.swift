import Foundation
import PDFKit
import UIKit

/// A PDF ready to show, send or share: bytes, page count and a copy on disk named for other apps.
struct RenderedPDF: Equatable {
    let data: Data
    let pageCount: Int
    /// The first page, drawn once for the preview at `previewWidth` points and `previewScale`.
    let firstPage: UIImage?
    /// Nil if it couldn't be written; sharing is then off.
    let file: URL?

    /// Nil if the invoice can't be printed (its totals can't be worked out).
    @MainActor
    init?(
        invoice: Invoice,
        settings: BusinessProfile,
        calendar: Calendar = .current,
        locale: Locale = .current,
        previewWidth: CGFloat = 210,
        previewScale: CGFloat = 2,
    ) {
        guard
            let document = try? InvoiceDocument(
                invoice: invoice,
                settings: settings,
                calendar: calendar,
                locale: locale,
            ) else { return nil }
        data = InvoicePDF.render(document)
        let pdf = PDFDocument(data: data)
        pageCount = pdf?.pageCount ?? 1
        firstPage = pdf?.page(at: 0)?.thumbnail(width: previewWidth, scale: previewScale)
        file = try? data.temporaryFile(named: SendInvoiceModel.fileName(for: invoice))
    }
}
