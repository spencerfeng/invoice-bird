import InvoiceKit
import PDFKit
import SwiftData
import SwiftUI

/// Invoice Template (boards TemplatePicker, TemplatePickerPremium): the six templates in a row, a large preview
/// of the one being looked at (the real first page of a sample invoice), and the accent colour. On the free
/// plan a card offers Premium and the other templates show ★ Premium; any colour can be chosen on either plan.
/// On the iPhone Duo's inner screen (board Templates) the templates, three across, and the colours sit in a column
/// beside a larger preview (`TemplatePickerLayout`).
struct TemplatePickerView: View {
    @State private var model: TemplatePickerModel
    @State private var preview: UIImage?
    /// The colour picker's colour: starts on the saved colour, so the picker opens where it was left.
    @State private var custom: Color
    @State private var showingPremium = false
    @State private var saveFailed = false
    /// The screen's width, which decides whether the preview fits beside the templates.
    @State private var width: CGFloat = 0
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize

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
                switch layout {
                case .stacked:
                    templates
                    previewSection
                    accentSection
                case .sideBySide:
                    HStack(alignment: .top, spacing: TemplatePickerLayout.gap) {
                        VStack(alignment: .leading, spacing: 18) {
                            templateGrid
                            accentSection
                        }
                        .frame(width: TemplatePickerLayout.columnWidth)
                        previewSection
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .background(Theme.background)
        .navigationTitle("Invoice Template")
        .navigationBarTitleDisplayMode(.inline)
        .task(id: previewKey) { drawPreview() }
        .sheet(isPresented: $showingPremium) {
            PremiumSheet(offersTemplateChoice: false)
        }
        // The colour picker shows the colour chosen, however it was chosen (a preset, or synced in).
        .onChange(of: model.selectedAccent) { _, accent in
            custom = accent.color
        }
        .onChange(of: custom) { _, colour in
            model.pickCustom(hex: colour.hex)
        }
        // Saved once the picker settles, not on every step of a drag, which also redrew the whole PDF. Here, not on
        // the circle, so folding or unfolding the iPhone Duo, which rearranges the screen, doesn't start it again.
        .task(id: model.pendingCustomHex) {
            guard model.pendingCustomHex != nil else { return }
            try? await Task.sleep(for: .milliseconds(350))
            guard !Task.isCancelled else { return }
            attempt { try model.customPickerSettled() }
        }
        .onChange(of: model.isPremium) { _, isPremium in
            guard isPremium else { return }
            do {
                try model.premiumArrived()
            } catch {
                saveFailed = true
            }
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private var layout: TemplatePickerLayout {
        TemplatePickerLayout(width: width, sizeClass: sizeClass, typeSize: typeSize)
    }

    /// The page's width in the preview.
    private var previewWidth: CGFloat {
        layout.previewWidth(in: width)
    }

    // MARK: Banner

    /// What Premium brings, as a card like the app's other hints (decided with Spencer, 2026-12-18). No ✕: the
    /// free plan can't choose these templates without it.
    private var banner: some View {
        EmptyStateCard(
            systemImage: "star.fill",
            title: "Unlock every template",
            message: "One upgrade unlocks all 6 templates.",
        ) {
            Button("See Premium") { showingPremium = true }
        }
    }

    // MARK: Templates

    private var templates: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 10) {
                ForEach(model.options) { option in
                    templateButton(option)
                }
            }
            .padding(.vertical, 2)
        }
        // Scrolls across the page's 16 pt margins to the safe area's edges, and no further: on the iPhone Duo the
        // system's column of bar buttons and tabs is at the side, and the thumbnails used to pass under it. A
        // scroll view draws into the safe area beside it, so it's clipped to its own frame.
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .padding(.horizontal, -16)
        .clipped()
    }

    /// Beside the preview: the same buttons, three across (board Templates).
    private var templateGrid: some View {
        LazyVGrid(
            columns: Array(repeating: GridItem(.flexible(), spacing: 10, alignment: .top), count: 3),
            spacing: 14,
        ) {
            ForEach(model.options) { option in
                templateButton(option)
            }
        }
        .padding(.vertical, 2)
    }

    private func templateButton(_ option: TemplatePickerModel.Option) -> some View {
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
                    PremiumTag()
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(model.previewing == option.template ? .isSelected : [])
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
        // Drawn again, sharper, when unfolding makes the page larger.
        hasher.combine(previewWidth)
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
        // Twice the page's width on screen: 480 on the iPhone, as before.
        preview = page.thumbnail(width: previewWidth * 2)
    }

    private var previewSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Preview"))
            VStack(spacing: 10) {
                PDFPagePreview(image: preview, width: previewWidth)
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
                    localized: "Classic is free, in any colour. Premium adds the other 5 templates. Anyone can preview them; there is nothing to buy per template. Sent invoices keep the template and colour they were sent with." // swiftlint:disable:this line_length
                ))
                .padding(.horizontal, -4)
            }
        }
    }

    /// The rainbow circle: the system colour picker (no opacity), on either plan.
    private var customSwatch: some View {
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
    }

    private func tap(_ accent: AccentColor) {
        attempt { try model.tap(accent) }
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
