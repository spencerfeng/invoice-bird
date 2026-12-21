import InvoiceKit
import SwiftUI

/// Invoice Bird Premium (board Premium): what one purchase unlocks, the templates, Get Premium with the App
/// Store's price, and Restore Purchases.
struct PremiumView: View {
    @State private var model: PremiumScreenModel
    /// Board PremiumLimit: New invoice or Duplicate is past the free plan's cap.
    private let limitNote: PremiumLimitNote?

    init(access: PremiumAccess, limitNote: PremiumLimitNote? = nil) {
        _model = State(initialValue: PremiumScreenModel(access: access))
        self.limitNote = limitNote
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                if let limitNote {
                    limitCard(limitNote)
                }
                header
                benefits
                templates
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 20)
        }
        .background(Theme.background)
        .closeButtonInBar()
        .safeAreaInset(edge: .bottom) { buyArea }
        .task { await model.loadPrice() }
        .alert(
            Text("Premium"),
            isPresented: Binding { model.problem != nil } set: {
                if !$0 {
                    model.problem = nil
                }
            },
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(verbatim: model.problem ?? "")
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "star.fill")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 72, height: 72)
                .background(Theme.accent, in: .rect(cornerRadius: 18))
                .accessibilityHidden(true)
                .padding(.top, limitNote == nil ? 52 : 0)
            Text("Invoice Bird Premium")
                .font(.title.bold())
                .fontDesign(.rounded)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("Everything, with one purchase. No subscription.")
                .font(.callout)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
    }

    /// "You've used your 2 free invoices for December." in bold, then when they come back, on a soft accent card.
    private func limitCard(_ note: PremiumLimitNote) -> some View {
        Text("\(Text(verbatim: note.title).bold()) \(Text(verbatim: note.detail))")
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Theme.accent.opacity(0.12), in: .rect(cornerRadius: 14))
            .padding(.top, 52)
    }

    private var benefits: some View {
        Card {
            VStack(spacing: 0) {
                BenefitRow(
                    systemImage: "infinity",
                    title: "Unlimited invoices",
                    detail: "Create as many as you need. Free includes 2 new invoices a month.",
                )
                CardDivider()
                BenefitRow(
                    systemImage: "square.on.square",
                    title: "All 6 templates",
                    detail: "Modern, Minimal, Bold, Elegant and Compact, plus Remove background for your logo.",
                )
                CardDivider()
                BenefitRow(
                    systemImage: "checkmark.icloud",
                    title: "iCloud sync and backup",
                    detail: "Your invoices and clients on all your Apple devices, and safe if you change phones.",
                )
            }
        }
    }

    /// The six templates, each in a colour of its own, as on the board.
    private var templates: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(InvoiceTemplate.allCases, id: \.self) { template in
                    VStack(spacing: 6) {
                        TemplateThumbnail(template: template, accent: Self.colour(for: template))
                            .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.line, lineWidth: 1) }
                        Text(verbatim: template.name)
                            .font(.caption)
                            .foregroundStyle(Theme.secondaryText)
                    }
                }
            }
            .padding(.vertical, 2)
        }
        .scrollClipDisabled()
        .accessibilityHidden(true)
    }

    /// As on the board, each template in a colour of its own. Only for this strip, so written here rather than
    /// taken from the accent presets.
    private static func colour(for template: InvoiceTemplate) -> Color {
        switch template {
        case .classic: AccentColor.ink.color
        case .modern: Color(red: 0x0F / 255, green: 0x76 / 255, blue: 0x6E / 255)
        case .minimal: Theme.secondaryText
        case .bold: Color(red: 0xB4 / 255, green: 0x41 / 255, blue: 0x0C / 255)
        case .elegant: Color(red: 0x8A / 255, green: 0x6D / 255, blue: 0x1F / 255)
        case .compact: Color(red: 0x24 / 255, green: 0x57 / 255, blue: 0xD6 / 255)
        }
    }

    private var buyArea: some View {
        VStack(spacing: 8) {
            MainActionButton(verbatim: model.buyTitle) {
                Task { await model.buy() }
            }
            .disabled(model.isBusy)
            .overlay {
                if model.isBusy {
                    ProgressView().tint(Theme.onAccent)
                }
            }
            Text("One-time purchase. Price shown in your App Store currency.")
                .font(.caption)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
            Button("Restore Purchases") {
                Task { await model.restore() }
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Theme.accent)
            .disabled(model.isBusy)
            // What App Review looks for beside a purchase: the licence and the privacy policy.
            HStack(spacing: 6) {
                Link("Terms of Use", destination: Website.termsOfUse)
                Text(verbatim: "·").accessibilityHidden(true)
                Link("Privacy Policy", destination: Website.privacy)
            }
            .font(.caption)
            .foregroundStyle(Theme.secondaryText)
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Theme.background)
    }
}

/// One thing Premium unlocks: an icon in a soft tile, a title and a line about it.
private struct BenefitRow: View {
    let systemImage: String
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: Theme.rowSpacing) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(Theme.accent)
                .frame(width: 40, height: 40)
                .background(Theme.accent.opacity(0.12), in: .rect(cornerRadius: 10))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold))
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(Theme.rowPadding)
        .accessibilityElement(children: .combine)
    }
}

#Preview("Premium") {
    NavigationStack { PremiumView(access: .preview) }
}

#Preview("Premium, past the free limit") {
    NavigationStack { PremiumView(access: .preview, limitNote: PremiumLimitNote(today: .now, calendar: .current)) }
}

#Preview("Premium, past the free limit, dark") {
    NavigationStack { PremiumView(access: .preview, limitNote: PremiumLimitNote(today: .now, calendar: .current)) }
        .preferredColorScheme(.dark)
}

#Preview("Premium, dark") {
    NavigationStack { PremiumView(access: .preview) }
        .preferredColorScheme(.dark)
}
