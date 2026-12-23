import InvoiceKit
import SwiftData
import SwiftUI

/// Settings (board Settings): Your business, the Premium card, Invoices, and PDF & sending.
struct SettingsView: View {
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context

    var body: some View {
        NavigationStack {
            Group {
                if let settings = profiles.current {
                    SettingsContent(settings: settings, context: context)
                }
            }
            .screenTitle("Settings")
        }
    }
}

/// The screens Settings opens.
private enum SettingsDestination: Hashable {
    case business, currency, tax, items, template
}

private struct SettingsContent: View {
    @State private var model: SettingsModel
    @State private var editingNumberFormat = false
    @State private var showingPremium = false
    @State private var saveFailed = false
    /// Restore Purchases at the bottom: the Premium screen's own model, so it says the same things.
    @State private var restoring = PremiumScreenModel(access: .shared)
    /// Read so the next number and the free count follow invoices made or deleted anywhere.
    @Query private var invoices: [Invoice]
    @Query private var savedItems: [SavedItem]

    init(settings: BusinessProfile, context: ModelContext) {
        _model = State(initialValue: SettingsModel(settings: settings, context: context))
    }

    var body: some View {
        let _ = invoices.count // swiftlint:disable:this redundant_discardable_let
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                NavigationLink(value: SettingsDestination.business) {
                    BusinessRow(settings: model.settings)
                }
                .buttonStyle(.plain)
                PremiumCard(
                    isPremium: model.isPremium,
                    used: model.freeInvoicesLine,
                    progress: model.freeInvoicesProgress,
                    sync: .shared,
                ) {
                    showingPremium = true
                }
                invoicesSection
                pdfSection
                helpSection
                restoreButton
                versionLine
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
            .readableWidth()
        }
        .navigationDestination(for: SettingsDestination.self) { destination in
            switch destination {
            case .business:
                BusinessProfileView(settings: model.settings, context: model.context)
            case .currency:
                CurrencyPickerView(selection: model.settings.currencyCode) { code in
                    $saveFailed.attempt { try model.setCurrency(code) }
                }
            case .tax:
                TaxSettingsView(settings: model.settings, context: model.context)
            case .items:
                ItemsView(settings: model.settings, context: model.context)
            case .template:
                TemplatePickerView(settings: model.settings, context: model.context)
            }
        }
        .sheet(isPresented: $editingNumberFormat) {
            NumberFormatSheet(settings: model.settings, context: model.context)
                .tint(Theme.accent)
        }
        .sheet(isPresented: $showingPremium) {
            PremiumSheet()
        }
        .saveFailedAlert(isPresented: $saveFailed)
        .alert(
            Text("Restore Purchases"),
            isPresented: Binding { restoring.problem != nil } set: {
                if !$0 {
                    restoring.problem = nil
                }
            },
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(verbatim: restoring.problem ?? "")
        }
    }

    /// The app's version and build.
    private var versionLine: some View {
        Text(SettingsModel.versionLine(info: Bundle.main.infoDictionary))
            .font(.footnote)
            .foregroundStyle(Theme.secondaryText)
            .frame(maxWidth: .infinity)
    }

    private var restoreButton: some View {
        Button("Restore Purchases") {
            Task {
                if await restoring.restore() {
                    showingPremium = true
                }
            }
        }
        .disabled(restoring.isBusy)
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(Theme.accent)
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    private var invoicesSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Invoices"))
            Card {
                Button { editingNumberFormat = true } label: {
                    SettingsRow(title: "Number format", value: model.numberFormat)
                }
                .buttonStyle(.plain)
                CardDivider()
                NavigationLink(value: SettingsDestination.currency) {
                    SettingsRow(title: "Currency", value: model.currency)
                }
                .buttonStyle(.plain)
                CardDivider()
                SettingsMenuRow(title: "Amounts are", value: model.amountsAre, look: .plain) {
                    ForEach(model.amountsChoices, id: \.self) { choice in
                        Button(choice.title) { $saveFailed.attempt { try model.setAmountsAre(choice.value) } }
                    }
                }
                .disabled(!model.canChangeAmountsAre)
                CardDivider()
                NavigationLink(value: SettingsDestination.tax) {
                    SettingsRow(title: "Tax", value: model.tax, showsChevron: true)
                }
                .buttonStyle(.plain)
                CardDivider()
                NavigationLink(value: SettingsDestination.items) {
                    SettingsRow(title: "Items", value: savedItems.count.formatted(), showsChevron: true)
                }
                .buttonStyle(.plain)
                CardDivider()
                SettingsMenuRow(title: "Payment terms", value: model.paymentTerms, look: .plain) {
                    ForEach(SettingsModel.paymentTermsChoices, id: \.self) { days in
                        Button(SettingsModel.termsTitle(days)) {
                            $saveFailed.attempt { try model.setPaymentTerms(days) }
                        }
                    }
                }
            }
        }
    }

    /// The website's Support and Privacy pages, opened in Safari.
    private var helpSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Help"))
            Card {
                WebsiteRow(title: "Support", destination: Website.support)
                CardDivider()
                WebsiteRow(title: "Privacy Policy", destination: Website.privacy)
            }
        }
    }

    private var pdfSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "PDF & sending"))
            Card {
                NavigationLink(value: SettingsDestination.template) {
                    SettingsRow(title: "Template", value: model.template, showsChevron: true)
                }
                .buttonStyle(.plain)
                CardDivider()
                SettingsMenuRow(title: "Paper size", value: model.paperSize, look: .plain) {
                    ForEach(PaperSize.allCases, id: \.self) { size in
                        Button(size.title) { $saveFailed.attempt { try model.setPaperSize(size) } }
                    }
                }
                CardDivider()
                SettingsMenuRow(title: "Send with", value: model.sendWith, look: .accent) {
                    ForEach(model.sendWithChoices, id: \.title) { choice in
                        Button(choice.title) { $saveFailed.attempt { try model.setSendWith(choice.method) } }
                    }
                }
            }
        }
    }
}

/// A row that opens one of the website's pages, with ↗ for leaving the app.
private struct WebsiteRow: View {
    let title: LocalizedStringKey
    let destination: URL

    var body: some View {
        Link(destination: destination) {
            CardRow {
                Text(title).foregroundStyle(.primary)
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Opens in Safari"))
    }
}

/// Your business: the logo (or a dashed Logo box), the name and what's inside.
private struct BusinessRow: View {
    let settings: BusinessProfile

    var body: some View {
        Card {
            CardRow(minHeight: 76) {
                logo
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: settings.name).font(.body.weight(.semibold))
                    Text("Name, address, email, tax ID")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 8)
        }
    }

    private var logo: some View {
        LogoTile(logo: settings.logoProcessedData) {
            Text("Logo").font(.caption2)
        }
    }
}

#if DEBUG
    #Preview("Settings") {
        SettingsView()
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Settings, dark") {
        SettingsView()
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }

    #Preview("Settings, iPhone Duo unfolded", traits: .duoUnfolded) {
        SettingsView()
            .modelContainer(AppModelContainer.preview)
            .duoUnfoldedSizeClasses()
    }
#endif
