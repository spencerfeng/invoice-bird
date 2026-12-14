import InvoiceKit
import SwiftUI
import UIKit

/// The top of the first page: the business (logo slot, name, details) and the title with the number. Each
/// template has a fixed logo slot that the logo scales to fit, so nothing else moves; with no logo the business
/// name fills the slot, and the name is always printed as text too (board TemplatesLogo).
struct InvoicePDFHeader: View {
    let document: InvoiceDocument

    var body: some View {
        switch document.template {
        case .classic: classic
        case .minimal: minimal
        case .compact: compact
        case .elegant: elegant
        case .modern: modern
        case .bold: bold
        }
    }

    private var accent: Color {
        document.accent.color
    }

    /// The name in bold under a logo (with no logo the slot already shows it).
    @ViewBuilder private func nameUnderLogo(size: CGFloat = 13, alignment: TextAlignment = .leading) -> some View {
        if document.business.logo != nil {
            Text(verbatim: document.business.name)
                .font(PDFStyle.font(size, .bold))
                .multilineTextAlignment(alignment)
                .padding(.top, 8)
        }
    }

    /// Classic: logo top left with the name in bold below it; the title on the right; a rule under it all.
    private var classic: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                LogoSlot(document: document, size: CGSize(width: 200, height: 56), alignment: .leading)
                nameUnderLogo()
                BusinessLines(document: document)
            }
            Spacer(minLength: 24)
            TitleBlock(document: document, color: accent)
        }
        .padding(.bottom, 16)
        .overlay(alignment: .bottom) { Rectangle().fill(accent).frame(height: 1.5) }
        .padding(.horizontal, PDFStyle.margin)
        .padding(.top, PDFStyle.margin)
    }

    /// Minimal: Classic, quieter: a smaller logo, lighter details, a grey title and no rule.
    private var minimal: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 0) {
                LogoSlot(document: document, size: CGSize(width: 170, height: 48), alignment: .leading)
                nameUnderLogo(size: 12)
                BusinessLines(document: document)
            }
            Spacer(minLength: 24)
            TitleBlock(
                document: document,
                color: Color(red: 0x9A / 255, green: 0xA4 / 255, blue: 0xB5 / 255),
                weight: .medium,
            )
        }
        .padding(.horizontal, PDFStyle.margin + 6)
        .padding(.top, PDFStyle.margin + 6)
    }

    /// Compact: a small logo on the same line as the name, the title in the accent on the right, a heavy accent
    /// rule under them and the details on one line below.
    private var compact: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 14) {
                if document.business.logo != nil {
                    LogoSlot(document: document, size: CGSize(width: 110, height: 36), alignment: .leading)
                    Rectangle()
                        .fill(Color(red: 0xD5 / 255, green: 0xD8 / 255, blue: 0xDF / 255))
                        .frame(width: 1, height: 30)
                }
                Text(verbatim: document.business.name).font(PDFStyle.font(18, .heavy))
                Spacer(minLength: 16)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: document.title)
                        .font(PDFStyle.font(18, .heavy))
                        .tracking(1.4)
                        .foregroundStyle(accent)
                    Text(verbatim: document.number).foregroundStyle(PDFStyle.grey)
                }
            }
            .padding(.bottom, 10)
            .overlay(alignment: .bottom) { Rectangle().fill(accent).frame(height: 4) }
            Text(verbatim: document.business.lines.joined(separator: " · "))
                .font(PDFStyle.font(9))
                .foregroundStyle(PDFStyle.grey)
                .padding(.top, 6)
        }
        .padding(.horizontal, PDFStyle.margin - 10)
        .padding(.top, PDFStyle.margin - 10)
    }

    /// Elegant: everything centred: the logo, the name, the details, a short accent rule and a spaced serif title.
    private var elegant: some View {
        VStack(spacing: 0) {
            LogoSlot(document: document, size: CGSize(width: 240, height: 64), alignment: .center)
            nameUnderLogo(alignment: .center)
            BusinessLines(document: document, alignment: .center)
                .multilineTextAlignment(.center)
            Rectangle().fill(accent).frame(width: 110, height: 1).padding(.top, 14).padding(.bottom, 10)
            Text(verbatim: document.title)
                .font(.system(size: 20, design: .serif))
                .tracking(6)
                .foregroundStyle(accent)
            Text(verbatim: document.number).foregroundStyle(PDFStyle.grey).padding(.top, 2)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, PDFStyle.margin)
        .padding(.top, PDFStyle.margin)
    }

    /// Modern: the logo stays on white with the title in the accent beside it, then a thin accent strip across
    /// the page, then the name and details.
    private var modern: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                LogoSlot(document: document, size: CGSize(width: 200, height: 56), alignment: .leading)
                Spacer(minLength: 24)
                TitleBlock(document: document, color: accent)
            }
            .padding(.horizontal, PDFStyle.margin - 4)
            .padding(.top, PDFStyle.margin - 8)
            .padding(.bottom, 20)
            accent.frame(height: 10)
            VStack(alignment: .leading, spacing: 0) {
                nameUnderLogo()
                BusinessLines(document: document)
            }
            .padding(.horizontal, PDFStyle.margin - 4)
            .padding(.top, 10)
        }
    }

    /// Bold: a full-width accent block with the logo on a white tile and the title in white, then the name and
    /// details under it.
    private var bold: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center) {
                LogoSlot(document: document, size: CGSize(width: 170, height: 48), alignment: .leading)
                    .padding(.vertical, 14)
                    .padding(.horizontal, 18)
                    .background(.white, in: .rect(cornerRadius: 14))
                Spacer(minLength: 24)
                VStack(alignment: .trailing, spacing: 2) {
                    Text(verbatim: document.title)
                        .font(PDFStyle.font(28, .black))
                        .tracking(2.2)
                    Text(verbatim: document.number).opacity(0.85)
                }
                .foregroundStyle(.white)
            }
            .padding(.horizontal, PDFStyle.margin - 12)
            .padding(.vertical, 30)
            .background(accent)
            VStack(alignment: .leading, spacing: 0) {
                nameUnderLogo()
                BusinessLines(document: document)
            }
            .padding(.horizontal, PDFStyle.margin - 12)
            .padding(.top, 10)
        }
    }
}

/// The logo scaled to fit its slot, or with no logo the business name filling it.
struct LogoSlot: View {
    let document: InvoiceDocument
    let size: CGSize
    let alignment: Alignment

    var body: some View {
        if let data = document.business.logo, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(width: size.width, height: size.height, alignment: alignment)
        } else {
            // The name takes the slot's height but isn't held to the logo's width: up to half the page, on one line.
            Text(verbatim: document.business.name)
                .font(PDFStyle.font(22, .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: document.paperSize.points.width / 2, alignment: alignment)
                .frame(height: size.height, alignment: alignment)
        }
    }
}

/// The business's address and contact line, small and grey.
struct BusinessLines: View {
    let document: InvoiceDocument
    var alignment: HorizontalAlignment = .leading

    var body: some View {
        VStack(alignment: alignment, spacing: 1) {
            ForEach(document.business.lines, id: \.self) { line in
                Text(verbatim: line)
            }
        }
        .font(PDFStyle.font(9))
        .foregroundStyle(PDFStyle.grey)
        .padding(.top, 3)
    }
}

/// "TAX INVOICE" and the number, right-aligned.
struct TitleBlock: View {
    let document: InvoiceDocument
    let color: Color
    var weight: Font.Weight = .bold
    var alignment: HorizontalAlignment = .trailing

    var body: some View {
        VStack(alignment: alignment, spacing: 2) {
            Text(verbatim: document.title)
                .font(PDFStyle.font(22, weight))
                .tracking(2.2)
                .foregroundStyle(color)
            Text(verbatim: document.number)
                .foregroundStyle(PDFStyle.grey)
        }
    }
}

extension InvoiceTemplate {
    /// Amount due and Total: the accent, or ink on Minimal.
    func amountColor(_ accent: AccentColor) -> Color {
        self == .minimal ? PDFStyle.ink : accent.color
    }

    /// The rules under the table heading and above Total: the accent, or a light grey on Minimal.
    func ruleColor(_ accent: AccentColor) -> Color {
        self == .minimal ? PDFStyle.rule : accent.color
    }
}
