#if DEBUG
    import SwiftData
    import SwiftUI

    /// The sample business's INV-0042 for the PDF screens' previews.
    @MainActor
    enum PreviewPDF {
        static var sample: RenderedPDF? {
            let context = AppModelContainer.preview.mainContext
            guard
                let settings = try? BusinessProfile.current(in: context),
                let invoice = try? context.fetch(FetchDescriptor<Invoice>()).first(where: { $0.number == "INV-0042" })
            else { return nil }
            return RenderedPDF(invoice: invoice, settings: settings)
        }

        static var sendModel: SendInvoiceModel? {
            let context = AppModelContainer.preview.mainContext
            guard
                let settings = try? BusinessProfile.current(in: context),
                let invoice = try? context.fetch(FetchDescriptor<Invoice>()).first(where: { $0.number == "INV-0042" })
            else { return nil }
            return SendInvoiceModel(invoice: invoice, settings: settings, context: context, canSendMail: true)
        }
    }
#endif
