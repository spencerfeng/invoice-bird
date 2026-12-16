import InvoiceKit
import PDFKit
import SwiftData
import SwiftUI

/// Invoice Template (boards TemplatePicker, TemplatePickerPremium): the six templates in a row, a large preview
/// of the one being looked at (the real first page of a sample invoice), and the accent colour. On the free
/// plan a banner offers Premium, the other templates show ★ Premium, and colours other than Ink ask for it.
struct TemplatePickerView: View {
    @State private var model: TemplatePickerModel
    @State private var preview: UIImage?
    /// The colour picker's colour: starts on the saved colour, so the picker opens where it was left.
    @State private var custom: Color
    @State private var askingPremium: String?
    @State private var showingPremium = false
    @State private var saveFailed = false

    init(settings: BusinessProfile, context: ModelContext) {
        _model = State(initialValue: TemplatePickerModel(settings: settings, context: context))
        _custom = State(initialValue: AccentColor.stored(settings.accentColor).color)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if model.showsPremiumBanner {
                    banner
                }
                templates
                previewSection
                accentSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationTitle("Invoice Template")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: previewKey) { drawPreview() }
        .alert(
            Text(verbatim: askingPremium ?? ""),
            isPresented: Binding { askingPremium != nil } set: {
                if !$0 {
                    askingPremium = nil
                }
            },
        ) {
            Button("See Premium") { showingPremium = true }
            Button("Not now", role: .cancel) {}
        } message: {
            Text("""
            Classic is black on the free plan. Premium adds accent colours for every template, \
            plus the 5 other templates, unlimited invoices and iCloud sync.
            """)
        }
        .sheet(isPresented: $showingPremium) {
            PremiumSoonSheet()
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    // MARK: Banner

    /// The text gets the room it needs: See Premium beside it when that fits, else on its own line under it.
    /// The star is centred on the text.
    private var banner: some View {
        Card {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Theme.rowSpacing) {
                    star
                    bannerText.fixedSize()
                    Spacer(minLength: 8)
                    seePremium
                }
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: Theme.rowSpacing) {
                        star
                        bannerText
                    }
                    seePremium
                        .padding(.leading, Self.starWidth + Theme.rowSpacing)
                }
            }
            .padding(.horizontal, Theme.rowPadding)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private static let starWidth: CGFloat = 14

    private var star: some View {
        Image(systemName: "star.fill")
            .font(.footnote)
            .foregroundStyle(Theme.accent)
            .frame(width: Self.starWidth)
            .accessibilityHidden(true)
    }

    private var bannerText: some View {
        Text("One Premium upgrade unlocks every template")
            .font(.subheadline.weight(.medium))
    }

    private var seePremium: some View {
        Button("See Premium") { showingPremium = true }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Theme.accent)
    }

    // MARK: Templates

    private var templates: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(model.options) { option in
                    Button { attempt { try model.tap(option.template) } } label: {
                        VStack(spacing: 6) {
                            TemplateThumbnail(template: option.template, accent: model.selectedAccent.printable.color)
                                .overlay {
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(
                                            model.previewing == option.template ? Theme.accent : Theme.line,
                                            lineWidth: model.previewing == option.template ? 2 : 1,
                                        )
                                }
                            Text(verbatim: option.name)
                                .font(.subheadline.weight(.semibold))
                            if option.showsPremiumBadge {
                                // The board's "★ Premium": a small star close to the word, not a full-size icon.
                                HStack(spacing: 2) {
                                    Image(systemName: "star.fill")
                                        .font(.system(size: 9, weight: .semibold))
                                        .imageScale(.small)
                                        .accessibilityHidden(true)
                                    Text("Premium")
                                }
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                            }
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(model.previewing == option.template ? .isSelected : [])
                }
            }
            .padding(.vertical, 2)
        }
        .scrollClipDisabled()
    }

    // MARK: Preview

    /// Changes whenever anything the preview shows does: the template and colour, and the business's details
    /// (a change synced in while the screen is open redraws it too).
    private var previewKey: Int {
        let settings = model.settings
        var hasher = Hasher()
        hasher.combine(model.previewing)
        hasher.combine(model.selectedAccent)
        hasher.combine(settings.name)
        hasher.combine(settings.email)
        hasher.combine(settings.phone)
        hasher.combine(settings.website)
        hasher.combine(settings.address)
        hasher.combine(settings.taxID)
        hasher.combine(settings.countryCode)
        hasher.combine(settings.currencyCode)
        hasher.combine(settings.paperSize)
        hasher.combine(settings.notRegistered)
        hasher.combine(settings.defaultAmountsAre)
        hasher.combine(settings.defaultTaxRate?.parts)
        hasher.combine(settings.paymentDetails)
        hasher.combine(settings.numberPrefix)
        hasher.combine(settings.nextInvoiceNumber)
        hasher.combine(settings.logoProcessedData)
        return hasher.finalize()
    }

    private func drawPreview() {
        guard
            let document = model.previewDocument,
            let page = PDFDocument(data: InvoicePDF.render(document))?.page(at: 0)
        else {
            preview = nil
            return
        }
        preview = page.thumbnail(width: 480)
    }

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Preview"))
            VStack(spacing: 10) {
                PDFPagePreview(image: preview, width: 240)
                    .accessibilityLabel(Text("Preview of \(model.previewing.name)"))
                if let note = model.previewNote {
                    Text(verbatim: note)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                        .multilineTextAlignment(.center)
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity)
            .background(Theme.field, in: .rect(cornerRadius: 18))
        }
    }

    // MARK: Accent colour

    private var accentSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionCaption(text: String(localized: "Accent colour")).padding(.bottom, -4)
            HStack(spacing: 14) {
                ForEach(AccentColor.presets, id: \.self) { accent in
                    Button { tap(accent) } label: {
                        Swatch(color: accent.color, isSelected: model.selectedAccent == accent)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(verbatim: accent.name ?? ""))
                    .accessibilityAddTraits(model.selectedAccent == accent ? .isSelected : [])
                }
                customSwatch
            }
            if model.showsPremiumBanner {
                Footnote(text: String(
                    localized: "Classic is free. Premium adds the other 5 templates and accent colours for all 6, Classic included. Anyone can preview them; there is nothing to buy per template. Sent invoices keep the template and colour they were sent with." // swiftlint:disable:this line_length
                ))
                .padding(.horizontal, -4)
            }
        }
    }

    /// The rainbow circle: the system colour picker (no opacity) on Premium; on the free plan it asks first.
    @ViewBuilder private var customSwatch: some View {
        if model.isPremium {
            ColorPicker(selection: $custom, supportsOpacity: false) {
                Text("Custom colour")
            }
            .labelsHidden()
            .frame(width: 44, height: 44)
            .overlay {
                // A saved custom colour is selected: the ring the presets get.
                if model.selectsCustom {
                    Circle().strokeBorder(Color.primary, lineWidth: 2).padding(-2)
                }
            }
            // Saved once the picker settles, not on every step of a drag, which also redrew the whole PDF.
            .task(id: custom.hex) {
                guard custom.hex != model.selectedAccent.hex else { return }
                try? await Task.sleep(for: .milliseconds(350))
                guard !Task.isCancelled else { return }
                attempt { try model.chooseCustom(hex: custom.hex) }
            }
        } else {
            Button { askingPremium = String(localized: "Custom colours are Premium") } label: {
                Circle()
                    .fill(AngularGradient(
                        colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red],
                        center: .center,
                    ))
                    .overlay { Circle().fill(.white).padding(11) }
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Custom colour"))
        }
    }

    private func tap(_ accent: AccentColor) {
        attempt {
            if case let .needsPremium(title) = try model.tap(accent) {
                askingPremium = title
            }
        }
    }

    private func attempt(_ change: () throws -> Void) {
        $saveFailed.attempt(change)
    }
}

/// A preset colour's circle: a ring around it when selected.
private struct Swatch: View {
    let color: Color
    let isSelected: Bool

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 40, height: 40)
            .padding(3)
            .overlay {
                if isSelected {
                    Circle().strokeBorder(Color.primary, lineWidth: 2)
                }
            }
            .frame(width: 46, height: 46)
            .contentShape(.circle)
    }
}

/// A template's outline (board TemplatePicker): the shape of its header in the accent, grey lines for the rest.
private struct TemplateThumbnail: View {
    let template: InvoiceTemplate
    let accent: Color

    var body: some View {
        ZStack(alignment: .top) {
            Color.white
            VStack(alignment: template == .elegant ? .center : .leading, spacing: 5) {
                header
                Group {
                    line(0.7)
                    line(0.5)
                }
                Spacer().frame(height: 4)
                line(0.85)
                line(0.85)
                line(0.85)
                HStack {
                    Spacer()
                    Capsule().fill(accent).frame(width: 30, height: 5)
                }
                .padding(.top, 4)
            }
            .padding(.horizontal, 8)
        }
        .frame(width: 88, height: 112)
        .clipShape(.rect(cornerRadius: 8))
        .accessibilityHidden(true)
    }

    @ViewBuilder private var header: some View {
        switch template {
        case .classic:
            Rectangle().fill(accent).frame(height: 2).padding(.top, 14).padding(.horizontal, -8)
        case .modern:
            Rectangle().fill(accent).frame(height: 14).padding(.horizontal, -8)
        case .minimal:
            Color.clear.frame(height: 14)
        case .bold:
            Rectangle().fill(accent).frame(height: 28).padding(.horizontal, -8)
        case .elegant:
            Rectangle().fill(accent).frame(width: 30, height: 2).padding(.top, 14)
        case .compact:
            HStack(spacing: 4) {
                RoundedRectangle(cornerRadius: 2).fill(accent).frame(width: 10, height: 10)
                line(0.4)
            }
            .padding(.top, 8)
        }
    }

    private func line(_ share: CGFloat) -> some View {
        Capsule().fill(Color(white: 0.88)).frame(width: 72 * share, height: 4)
    }
}

#if DEBUG
    @MainActor private func previewTemplates() -> some View {
        let context = AppModelContainer.preview.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        return NavigationStack { TemplatePickerView(settings: profile, context: context) }
    }

    #Preview("Invoice Template") {
        previewTemplates()
    }

    #Preview("Invoice Template, dark") {
        previewTemplates()
            .preferredColorScheme(.dark)
    }
#endif
