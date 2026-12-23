import InvoiceKit
import SwiftData
import SwiftUI

/// The tax settings (board TaxSettings): country, not registered, new-invoice defaults, and live and archived rates.
struct TaxSettingsView: View {
    @State private var model: TaxSettingsModel
    @State private var editing: RateEditTarget?
    /// Archive or Delete confirmed in the rate's sheet, done once the sheet has closed.
    @State private var removing: TaxRate?
    @State private var saveFailed = false
    @Query(sort: \TaxRate.createdAt) private var allRates: [TaxRate]

    init(settings: BusinessProfile, context: ModelContext) {
        _model = State(initialValue: TaxSettingsModel(settings: settings, context: context))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                countrySection
                notRegisteredSection
                if !model.settings.notRegistered {
                    defaultsSection
                }
                ratesSection
                if !archived.isEmpty {
                    archivedSection
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
        }
        .background(Theme.background)
        .navigationTitle("Tax")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $editing, onDismiss: removeConfirmedRate) { target in
            RateEditView(rate: target.rate, settings: model.settings, context: model.context) {
                removing = target.rate
            }
            .tint(Theme.accent)
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private var countrySection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionCaption(text: String(localized: "Country")).padding(.bottom, -6)
            Card {
                SettingsRow(title: "Country", value: model.country)
            }
            Footnote(
                text: String(
                    localized: "Change it in Your Business. It sets your currency. Your rates stay as they are."
                )
            )
        }
    }

    private var notRegisteredSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Card {
                CardRow {
                    Toggle(isOn: Binding(
                        get: { model.settings.notRegistered },
                        set: { value in $saveFailed.attempt { try model.setNotRegistered(value) } },
                    )) {
                        Text(verbatim: model.notRegisteredLabel)
                    }
                    .toggleStyle(CheckboxToggleStyle())
                }
            }
            if let note = model.notRegisteredNote {
                Footnote(text: note)
            }
        }
    }

    private var defaultsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionCaption(text: String(localized: "Defaults for new invoices")).padding(.bottom, -6)
            Card {
                SettingsMenuRow(title: "Amounts are", value: model.amountsAre.title) {
                    ForEach(model.amountsChoices) { choice in
                        Button(choice.title) { $saveFailed.attempt { try model.setAmountsAre(choice.amountsAre) } }
                    }
                }
                CardDivider()
                SettingsMenuRow(title: "Default rate", value: model.defaultRateTitle) {
                    if rates.isEmpty {
                        Text("Add a rate first")
                    }
                    ForEach(rates) { rate in
                        Button(rate.parts.summary) { $saveFailed.attempt { try model.setDefaultRate(rate) } }
                    }
                }
            }
            Footnote(text: String(localized: "You can still change these on any invoice or item."))
        }
    }

    private var ratesSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionCaption(text: String(localized: "Your tax rates")).padding(.bottom, -6)
            Card {
                ForEach(rates) { rate in
                    Button { editing = .edit(rate) } label: {
                        SettingsRow(
                            title: Text(verbatim: rate.parts.displayName),
                            value: TaxRateParts.percentText(rate.parts.combinedPercent),
                            showsChevron: true,
                        )
                    }
                    .buttonStyle(.plain)
                    CardDivider()
                }
                Button { editing = .new } label: {
                    CardRow {
                        Label("Add a Rate", systemImage: "plus")
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.accent)
                        Spacer()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            Footnote(text: String(
                localized: "Tap a rate to rename it or change its %. Changes apply to drafts and new invoices; sent invoices keep what they had. Rates used on invoices or saved items can be archived but not deleted, so past invoices stay correct." // swiftlint:disable:this line_length
            ))
        }
    }

    private var archivedSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Archived"))
            Card {
                ForEach(archived) { rate in
                    LabeledCardRow(Text(verbatim: rate.parts.displayName)) {
                        HStack(spacing: Theme.rowSpacing) {
                            Text(verbatim: TaxRateParts.percentText(rate.parts.combinedPercent))
                                .foregroundStyle(Theme.secondaryText)
                            Text(verbatim: "·").foregroundStyle(Theme.secondaryText)
                            Button("Restore") { $saveFailed.attempt { try model.restore(rate) } }
                                .fontWeight(.semibold)
                                .foregroundStyle(Theme.accent)
                        }
                    }
                    if rate != archived.last {
                        CardDivider()
                    }
                }
            }
        }
    }

    private var rates: [TaxRate] {
        TaxSettingsModel.live(allRates)
    }

    private var archived: [TaxRate] {
        TaxSettingsModel.archived(allRates)
    }

    private func removeConfirmedRate() {
        guard let rate = removing else { return }
        removing = nil
        $saveFailed.attempt { try model.remove(rate) }
    }
}

/// Which rate the sheet opens for.
enum RateEditTarget: Identifiable {
    case new
    case edit(TaxRate)

    var rate: TaxRate? {
        if case let .edit(rate) = self {
            return rate
        }
        return nil
    }

    /// Nil for a new rate.
    var id: PersistentIdentifier? {
        rate?.persistentModelID
    }
}

#if DEBUG
    @MainActor private func previewTax(notRegistered: Bool = false) -> some View {
        let container = AppModelContainer.preview
        let context = container.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        profile.notRegistered = notRegistered
        return NavigationStack { TaxSettingsView(settings: profile, context: context) }
            .modelContainer(container)
    }

    #Preview("Tax") {
        previewTax()
    }

    #Preview("Tax, dark") {
        previewTax()
            .preferredColorScheme(.dark)
    }

    #Preview("Tax, not registered") {
        previewTax(notRegistered: true)
    }

    #Preview("Tax, not registered, dark") {
        previewTax(notRegistered: true)
            .preferredColorScheme(.dark)
    }
#endif
