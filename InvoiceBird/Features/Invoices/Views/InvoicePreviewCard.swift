import InvoiceKit
import SwiftUI

/// The detail's preview (board InvoiceDetail): a small white page drawn from the invoice, with its title,
/// number, Bill to, lines, total and notes. Phase 9 replaces it with the real PDF and its full preview.
struct InvoicePreviewCard: View {
    let invoice: Invoice
    let settings: BusinessProfile

    var body: some View {
        VStack(spacing: 8) {
            page
                .padding(18)
                .frame(maxWidth: .infinity)
                .background(Theme.field, in: .rect(cornerRadius: 18))
            Text(settings.paperSize == .letter ? "Letter" : "A4")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Invoice preview"))
    }

    /// Always light, like the PDF.
    private var page: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Text(verbatim: settings.name)
                    .font(.system(size: 8, weight: .semibold))
                Spacer()
                VStack(alignment: .trailing, spacing: 1) {
                    Text(verbatim: documentTitle.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .tracking(0.8)
                    Text(verbatim: invoice.number)
                        .font(.system(size: 7))
                        .foregroundStyle(.secondary)
                }
            }
            Text("Bill to")
                .font(.system(size: 7))
                .foregroundStyle(.secondary)
                .padding(.top, 14)
            Text(verbatim: invoice.client?.name ?? "")
                .font(.system(size: 8, weight: .semibold))
            VStack(spacing: 0) {
                ForEach(invoice.sortedItems.prefix(6)) { item in
                    HStack {
                        Text(verbatim: item.quantity == 1 ? item
                            .itemDescription : "\(item.itemDescription) × \(item.quantity)")
                        Spacer()
                        Text(verbatim: lineAmount(item))
                    }
                    .font(.system(size: 7))
                    .padding(.vertical, 5)
                    .overlay(alignment: .bottom) { Rectangle().fill(.black.opacity(0.06)).frame(height: 1) }
                }
            }
            .padding(.top, 14)
            HStack {
                Spacer()
                Text(verbatim: String(localized: "Total \((try? invoice.totals().total.text()) ?? "")"))
                    .font(.system(size: 9, weight: .bold))
            }
            .padding(.top, 10)
            Spacer(minLength: 12)
            Text(verbatim: invoice.notes)
                .font(.system(size: 6.5))
                .foregroundStyle(.secondary)
                .lineLimit(3)
        }
        .lineLimit(1)
        .padding(16)
        .frame(width: 210, height: 272, alignment: .topLeading)
        .background(.white, in: .rect(cornerRadius: 3))
        .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
        .environment(\.colorScheme, .light)
        .foregroundStyle(Color(red: 0.08, green: 0.09, blue: 0.12))
    }

    private var documentTitle: String {
        CountryTax(countryCode: settings.countryCode).documentTitle(registered: !settings.notRegistered)
    }

    private func lineAmount(_ item: LineItem) -> String {
        guard let currency = Currency(code: invoice.currencyCode) else { return "" }
        return Money.lineAmount(quantity: item.quantity, unitPrice: item.unitPrice, currency: currency).text()
    }
}
