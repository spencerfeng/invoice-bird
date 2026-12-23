import InvoiceKit
import SwiftData
import SwiftUI

/// The rate sheet (boards RateEdit, RateEditCA): the heading shows tax on 100 as typed; a used rate can be archived, an
/// unused one deleted, each confirmed. Saves only on ✓.
struct RateEditView: View {
    @State private var model: RateEditModel
    @State private var confirmingRemoval = false
    @State private var saveFailed = false
    @Environment(\.dismiss) private var dismiss
    @ScaledMetric(relativeTo: .subheadline) private var percentWidth: CGFloat = 104
    @Environment(\.dynamicTypeSize) private var typeSize

    /// Asked to archive or delete the rate; the Tax screen does it once this sheet has closed.
    private let onRemove: () -> Void

    init(rate: TaxRate?, settings: BusinessProfile, context: ModelContext, onRemove: @escaping () -> Void = {}) {
        _model = State(initialValue: RateEditModel(rate: rate, settings: settings, context: context))
        self.onRemove = onRemove
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    heading
                    nameSection
                    rateSection
                    if let removal = model.removal {
                        removeSection(removal)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle(model.title)
            .navigationBarTitleDisplayMode(.inline)
            .sheetActions(canConfirm: model.canSave, onCancel: { dismiss() }, onConfirm: save)
            .holdsStore()
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private var heading: some View {
        HeadlineCard(caption: model.headingName, value: model.headingPercent, detail: model.headingExample ?? " ")
    }

    private var nameSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionCaption(text: String(localized: "Name")).padding(.bottom, -6)
            TextField("Name", text: $model.name, prompt: Text("e.g. \(model.namePrompt)"))
                .accessibilityLabel(Text("Name"))
                .font(.subheadline)
                .padding(.horizontal, Theme.rowPadding)
                .frame(minHeight: 46)
                .background(Theme.card, in: .rect(cornerRadius: Theme.cardCornerRadius))
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.cardCornerRadius)
                        .strokeBorder(model.nameError == nil ? Theme.line : Theme.danger, lineWidth: 1)
                }
            if let error = model.nameError {
                errorText(error).padding(.horizontal, 8)
            }
            Footnote(text: String(localized: "Shown on invoices next to the tax amount."))
        }
    }

    private var rateSection: some View {
        let titles = model.partTitles
        return VStack(alignment: .leading, spacing: 6) {
            SectionCaption(text: String(localized: "Rate")).padding(.bottom, -6)
            Card {
                percentRow(title: titles[0], text: $model.percent, error: model.percentError)
                CardDivider()
                if model.hasSecondPart {
                    percentRow(title: titles[1], text: $model.secondPercent, error: model.secondPercentError)
                    CardDivider()
                    linkRow("Use a Single Rate") { model.useSingleRate() }
                } else {
                    linkRow("+ Add a Second Part (e.g. PST)") { model.addSecondPart() }
                }
            }
            Footnote(text: String(
                localized: "Up to 3 decimal places. Two parts are for combined taxes like GST + PST; each part gets its own line on the PDF." // swiftlint:disable:this line_length
            ))
        }
    }

    private func linkRow(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            CardRow {
                Text(title)
                    .fontWeight(.semibold)
                    .foregroundStyle(Theme.accent)
                Spacer()
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    /// Already worded by the model, as setup's errors are.
    private func errorText(_ text: String) -> some View {
        Label {
            Text(verbatim: text)
        } icon: {
            Image(systemName: "exclamationmark.circle.fill")
        }
        .font(.caption)
        .foregroundStyle(Theme.danger)
    }

    private func percentRow(title: String, text: Binding<String>, error: String?) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            LabeledCardRow(Text(verbatim: title), hidesLabelFromVoiceOver: true) {
                HStack(spacing: Theme.rowSpacing) {
                    TextField("Rate", text: text, prompt: Text(verbatim: "0"))
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .monospacedDigit()
                        // Capped so the % sign still fits beside it at the largest text sizes.
                        .frame(width: min(percentWidth, 220))
                        .fieldBox(isInvalid: error != nil)
                        .accessibilityLabel(Text(verbatim: title))
                    Text(verbatim: "%").foregroundStyle(Theme.secondaryText)
                }
            }
            if let error {
                errorText(error)
                    .padding(.horizontal, Theme.rowPadding)
                    .padding(.bottom, 10)
                    // Under the field: at the row's end, or at its start once the label is above it.
                    .frame(
                        maxWidth: .infinity,
                        alignment: LabeledRowArrangement(typeSize).isStacked ? .leading : .trailing,
                    )
            }
        }
    }

    private func removeSection(_ removal: RateEditModel.Removal) -> some View {
        let title: LocalizedStringKey = removal == .archive ? "Archive This Rate" : "Delete This Rate"
        return VStack(alignment: .leading, spacing: 8) {
            SecondaryActionButton(title: title, role: .destructive) { confirmingRemoval = true }
                .confirmDestructive(
                    title,
                    isPresented: $confirmingRemoval,
                    message: removal == .archive ? archiveMessage :
                        "Deletes this rate. No invoice or saved item uses it.",
                    action: remove,
                )
            if let usage = model.usage {
                Footnote(text: usage)
            }
        }
    }

    private var archiveMessage: LocalizedStringKey {
        guard model.savedItemsUsing > 0 else {
            return """
            It leaves the rate menus. Invoices that use it stay as they are, \
            and you can restore it under Archived.
            """
        }
        return """
        It leaves the rate menus. Invoices that use it stay as they are. Saved items that use it take your default \
        rate, or No tax without one, when you add them to an invoice. You can restore it under Archived.
        """
    }

    private func save() {
        do {
            try model.save()
            dismiss()
        } catch {
            saveFailed = true
        }
    }

    /// Closes first: the rate goes once nothing on screen reads it.
    private func remove() {
        onRemove()
        dismiss()
    }
}

#if DEBUG
    @MainActor private func previewRate(_ name: String?) -> some View {
        let context = AppModelContainer.preview.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        let rate = name.flatMap { name in try? context.fetch(FetchDescriptor<TaxRate>()).first { $0.name == name } }
        return RateEditView(rate: rate, settings: profile, context: context)
    }

    #Preview("Edit rate") {
        previewRate("GST")
    }

    #Preview("New rate, dark") {
        previewRate(nil)
            .preferredColorScheme(.dark)
    }
#endif
