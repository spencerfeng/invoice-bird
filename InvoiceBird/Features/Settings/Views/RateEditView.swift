import InvoiceKit
import SwiftData
import SwiftUI

/// New rate / Edit rate (boards RateEdit, RateEditCA): the heading shows the tax on 100 as it's typed; a used
/// rate can be archived, an unused one deleted, each confirmed. Saves only on ✓.
struct RateEditView: View {
    @State private var model: RateEditModel
    @State private var confirmingRemoval = false
    @State private var saveFailed = false
    @Environment(\.dismiss) private var dismiss
    @ScaledMetric(relativeTo: .subheadline) private var percentWidth: CGFloat = 104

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
                    linkRow("Use a single rate") { model.useSingleRate() }
                } else {
                    linkRow("+ Add a second part (e.g. PST)") { model.addSecondPart() }
                }
            }
            Footnote(text: String(
                localized: "Up to 3 decimal places, e.g. 8.875. Two parts are for combined taxes like GST + PST; each part gets its own line on the PDF." // swiftlint:disable:this line_length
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
            CardRow {
                Text(verbatim: title)
                Spacer()
                TextField("Rate", text: text, prompt: Text(verbatim: "0"))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: percentWidth)
                    .fieldBox(isInvalid: error != nil)
                Text(verbatim: "%").foregroundStyle(Theme.secondaryText)
            }
            if let error {
                errorText(error)
                    .padding(.horizontal, Theme.rowPadding)
                    .padding(.bottom, 10)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
    }

    private func removeSection(_ removal: RateEditModel.Removal) -> some View {
        let title: LocalizedStringKey = removal == .archive ? "Archive this rate" : "Delete this rate"
        return VStack(alignment: .leading, spacing: 8) {
            SecondaryActionButton(title: title, role: .destructive) { confirmingRemoval = true }
                .confirmDestructive(
                    title,
                    isPresented: $confirmingRemoval,
                    message: removal == .archive ? archiveMessage : "Deletes this rate. It isn't used on any invoice.",
                    action: remove,
                )
            if let usage = model.usage {
                Footnote(text: usage)
            }
        }
    }

    private var archiveMessage: LocalizedStringKey {
        """
        It leaves the rate menus. Invoices that use it stay as they are, \
        and you can restore it under Archived.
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
