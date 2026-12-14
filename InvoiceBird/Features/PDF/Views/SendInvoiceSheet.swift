import SwiftUI

/// Send INV-0042 (board SendSheet): Apple Mail or another email app, a preview of the email, Remember my choice.
struct SendInvoiceSheet: View {
    @Bindable var model: SendInvoiceModel
    let pdfSize: Int
    let canSendMail: Bool
    let onSend: (SendMethod) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Send \(model.invoice.number)")
                        .font(.title2.bold())
                        .fontDesign(.rounded)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    CircleButton(title: "Close", systemImage: "xmark") { dismiss() }
                }
                VStack(spacing: 8) {
                    if canSendMail {
                        option(.appleMail, "Apple Mail", "Pre-filled, PDF attached, stays in this app")
                    }
                    option(.otherApp, "Another email app", "Gmail, Outlook, Spark… via share sheet")
                }
                if model.method == .appleMail {
                    mailPreview
                } else {
                    Text("Opens the share sheet with the PDF. The subject and message are copied, ready to paste.")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                        .padding(Theme.rowPadding)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line, lineWidth: 1) }
                }
                Toggle(isOn: $model.remembersChoice) {
                    Text("Remember my choice (change in Settings)")
                        .font(.subheadline)
                        .foregroundStyle(Theme.secondaryText)
                }
                .toggleStyle(.switch)
                .tint(Theme.accent)
                MainActionButton(title: model.method == .appleMail ? "Open in Mail" : "Choose app") {
                    onSend(model.method)
                }
                Text(model.method == .appleMail ?
                    "Marked as Sent automatically when Mail reports it was sent." :
                    "After sharing, you'll be asked whether you sent it.")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)
            .padding(.bottom, 20)
        }
        .background(Theme.card)
        .presentationDetents([.large])
    }

    private func option(
        _ method: SendMethod,
        _ title: LocalizedStringKey,
        _ subtitle: LocalizedStringKey,
    ) -> some View {
        let isOn = model.method == method
        return Button { model.method = method } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(subtitle).font(.footnote).foregroundStyle(Theme.secondaryText)
                }
                Spacer()
                Image(systemName: isOn ? "largecircle.fill.circle" : "circle")
                    .font(.title3)
                    .foregroundStyle(isOn ? Theme.accent : Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, Theme.rowPadding)
            .frame(minHeight: 60)
            .background(Theme.card, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(isOn ? Theme.accent : Theme.line, lineWidth: 2) }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private var mailPreview: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Mail composer preview")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
                .padding(.horizontal, Theme.rowPadding)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Theme.field)
            previewRow("To:", model.recipients.joined(separator: ", "))
            CardDivider()
            previewRow("Subject:", model.subject)
            CardDivider()
            Text(verbatim: model.body)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .padding(.horizontal, Theme.rowPadding)
                .padding(.vertical, 10)
            HStack(spacing: 10) {
                Text(verbatim: "PDF")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 30, height: 38)
                    .background(Color(red: 0.79, green: 0.22, blue: 0.17), in: .rect(cornerRadius: 4))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text(verbatim: model.fileName).font(.footnote.weight(.semibold))
                    Text(verbatim: Int64(pdfSize).formatted(.byteCount(style: .file)))
                        .font(.caption)
                        .foregroundStyle(Theme.secondaryText)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.field, in: .rect(cornerRadius: 10))
            .padding(.horizontal, Theme.rowPadding)
            .padding(.bottom, 12)
        }
        .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line, lineWidth: 1) }
        .clipShape(.rect(cornerRadius: 14))
    }

    private func previewRow(_ label: LocalizedStringKey, _ value: String) -> some View {
        HStack(spacing: 4) {
            Text(label).foregroundStyle(Theme.secondaryText)
            Text(verbatim: value)
        }
        .font(.subheadline)
        .padding(.horizontal, Theme.rowPadding)
        .padding(.vertical, 10)
    }
}

#if DEBUG
    #Preview("Send") {
        if let model = PreviewPDF.sendModel {
            SendInvoiceSheet(model: model, pdfSize: 86000, canSendMail: true) { _ in }
        }
    }

    #Preview("Send, dark") {
        if let model = PreviewPDF.sendModel {
            SendInvoiceSheet(model: model, pdfSize: 86000, canSendMail: true) { _ in }
                .preferredColorScheme(.dark)
        }
    }
#endif
