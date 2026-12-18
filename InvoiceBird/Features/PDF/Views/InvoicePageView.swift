import InvoiceKit
import SwiftUI

/// One page of an invoice's PDF (board PDF): the template's header and the Bill to block on the first page, the
/// lines that fit, then on the last page the totals and the Payment and Notes footer. A longer invoice numbers
/// its pages ("Page 1 of 2"); a last page may hold only the totals.
struct InvoicePageView: View {
    let document: InvoiceDocument
    let lines: [InvoiceDocument.Line]
    let number: Int
    let count: Int

    private var isFirst: Bool {
        number == 1
    }

    private var isLast: Bool {
        number == count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if isFirst {
                InvoicePDFHeader(document: document)
                PartiesBlock(document: document)
                    .padding(.top, PDFStyle.Gap.parties)
                    .padding(.horizontal, PDFStyle.margin)
            }
            if isFirst || !lines.isEmpty {
                LinesTable(document: document, lines: lines)
                    .padding(.top, isFirst ? PDFStyle.Gap.firstLines : PDFStyle.margin)
                    .padding(.horizontal, PDFStyle.margin)
            }
            if isLast {
                TotalsBlock(document: document)
                    .padding(.top, lines.isEmpty && !isFirst ? PDFStyle.margin : PDFStyle.Gap.totals)
                    .padding(.horizontal, PDFStyle.margin)
            }
            Spacer(minLength: 0)
            if isLast {
                FooterBlock(document: document)
                    .padding(.horizontal, PDFStyle.margin)
            }
            Text("Page \(number) of \(count)")
                .font(PDFStyle.font(8))
                .foregroundStyle(PDFStyle.grey)
                .frame(maxWidth: .infinity)
                .padding(.top, PDFStyle.Gap.pageNumber)
                .opacity(count > 1 ? 1 : 0)
                .accessibilityHidden(count == 1)
                .padding(.bottom, PDFStyle.margin)
        }
        .font(PDFStyle.font(PDFStyle.body))
        .foregroundStyle(PDFStyle.ink)
        .frame(width: document.paperSize.points.width, height: document.paperSize.points.height, alignment: .top)
        .background(.white)
        .overlay {
            if document.isVoid {
                Text("VOID")
                    .font(PDFStyle.font(96, .heavy))
                    .tracking(12)
                    .foregroundStyle(Color(red: 0.71, green: 0.14, blue: 0.09).opacity(0.22))
                    .rotationEffect(.degrees(-24))
            }
        }
        .environment(\.colorScheme, .light)
    }
}

/// Bill to, Issued and Due, and Amount due.
struct PartiesBlock: View {
    let document: InvoiceDocument

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            VStack(alignment: .leading, spacing: 0) {
                PDFLabel(text: String(localized: "Bill to"))
                Text(verbatim: document.billTo.name).fontWeight(.semibold).padding(.top, 3)
                ForEach(document.billTo.lines, id: \.self) { line in
                    Text(verbatim: line).foregroundStyle(PDFStyle.softText)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .leading, spacing: 0) {
                PDFLabel(text: String(localized: "Issued"))
                Text(verbatim: document.issued).padding(.top, 3)
                PDFLabel(text: String(localized: "Due")).padding(.top, 10)
                Text(verbatim: document.due).padding(.top, 3)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            VStack(alignment: .trailing, spacing: 0) {
                // Bold prints the amount due large in its colour block, so here it gives the number instead.
                if document.template == .bold {
                    PDFLabel(text: String(localized: "Invoice no."))
                    Text(verbatim: document.number).padding(.top, 3)
                } else {
                    PDFLabel(text: String(
                        localized: "Amount due \(document.currencyCode)",
                        comment: "Above the amount due; %@ is the invoice's currency code, such as AUD.",
                    ))
                    Text(verbatim: document.amountDue)
                        .font(PDFStyle.font(20, .bold))
                        .foregroundStyle(document.template.amountColor(document.accent))
                        .padding(.top, 3)
                }
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

/// Description, Qty, Rate, the tax column (headed with the country's tax word) and Amount with the currency's code.
struct LinesTable: View {
    let document: InvoiceDocument
    let lines: [InvoiceDocument.Line]

    var body: some View {
        VStack(spacing: 0) {
            LineColumns(document: document, cells: [
                String(localized: "Description"),
                String(localized: "Qty"),
                String(localized: "Rate"),
                document.taxColumn ?? "",
                String(
                    localized: "Amount \(document.currencyCode)",
                    comment: "The lines' amount column; %@ is the invoice's currency code, such as AUD.",
                ),
            ].map { $0.uppercased() })
                .font(PDFStyle.font(8, .semibold))
                .tracking(0.64)
                .foregroundStyle(PDFStyle.grey)
                .padding(.vertical, 8)
                .overlay(alignment: .bottom) {
                    Rectangle().fill(document.template.ruleColor(document.accent)).frame(height: 1.5)
                }
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                LineRow(document: document, line: line)
            }
        }
    }
}

/// One line of the table, also measured on its own for page breaks.
struct LineRow: View {
    let document: InvoiceDocument
    let line: InvoiceDocument.Line

    var body: some View {
        LineColumns(document: document, cells: [line.description, line.quantity, line.rate, line.tax, line.amount])
            .padding(.vertical, 9)
            .overlay(alignment: .bottom) { Rectangle().fill(PDFStyle.rule).frame(height: 1) }
    }
}

/// A table row's cells at the board's proportions (5 : 0.8 : 1.4 : 1.1 : 1.4, 8 pt apart), numbers on the
/// right; the tax column is left out on an invoice with no tax.
struct LineColumns: View {
    let document: InvoiceDocument
    /// Description, quantity, rate, tax, amount.
    let cells: [String]

    var body: some View {
        let hasTax = document.taxColumn != nil
        let shares: [CGFloat] = hasTax ? [5, 0.8, 1.4, 1.1, 1.4] : [5, 0.8, 1.4, 1.4]
        let shown = hasTax ? cells : [cells[0], cells[1], cells[2], cells[4]]
        let width = document.paperSize.points.width - 2 * PDFStyle.margin - 8 * CGFloat(shares.count - 1)
        HStack(alignment: .top, spacing: 8) {
            ForEach(Array(shown.enumerated()), id: \.offset) { index, cell in
                Text(verbatim: cell)
                    .multilineTextAlignment(index == 0 ? .leading : .trailing)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(
                        width: width * shares[index] / shares.reduce(0, +),
                        alignment: index == 0 ? .leading : .trailing,
                    )
            }
        }
    }
}

/// Subtotal, the tax lines ("GST 10% on $1,800.00") and the total with its currency ("Total AUD"), with the
/// "Amounts are…" note on the left.
struct TotalsBlock: View {
    let document: InvoiceDocument

    var body: some View {
        HStack(alignment: .top) {
            if let note = document.amountsNote {
                Text(verbatim: note).foregroundStyle(PDFStyle.grey)
            }
            Spacer(minLength: 16)
            VStack(spacing: 5) {
                amountRow(String(localized: "Subtotal"), document.subtotal)
                ForEach(Array(document.taxRows.enumerated()), id: \.offset) { _, row in
                    amountRow(row.label, row.amount)
                }
                HStack {
                    Text("Total \(document.currencyCode)", comment: "%@ is the invoice's currency code, such as AUD.")
                    Spacer()
                    Text(verbatim: document.total)
                }
                .font(PDFStyle.font(13, .bold))
                .foregroundStyle(document.template.amountColor(document.accent))
                .padding(.top, 7)
                .overlay(alignment: .top) {
                    Rectangle().fill(document.template.ruleColor(document.accent)).frame(height: 1.5)
                }
                .padding(.top, 3)
            }
            .frame(width: 240)
        }
    }

    private func amountRow(_ label: String, _ amount: String) -> some View {
        HStack {
            Text(verbatim: label).foregroundStyle(PDFStyle.grey)
            Spacer()
            Text(verbatim: amount)
        }
    }
}

/// Payment details and Notes, side by side above the page number.
struct FooterBlock: View {
    let document: InvoiceDocument

    var body: some View {
        if document.payment != nil || document.notes != nil {
            HStack(alignment: .top, spacing: 24) {
                if let payment = document.payment {
                    footerColumn(String(localized: "Payment"), payment)
                }
                if let notes = document.notes {
                    footerColumn(String(localized: "Notes"), notes)
                }
            }
            .padding(.top, 14)
            .overlay(alignment: .top) { Rectangle().fill(PDFStyle.rule).frame(height: 1) }
        }
    }

    private func footerColumn(_ label: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            PDFLabel(text: label)
            Text(verbatim: text).foregroundStyle(PDFStyle.softText)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
