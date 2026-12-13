import InvoiceKit
import SwiftUI

/// Setup step 2 (boards OnboardTax, OnboardTaxFilled, OnboardTaxCA, OnboardTaxUnreg, OnboardTaxError).
/// Finish setup saves.
struct TaxStepView: View {
    @Bindable var model: TaxStepModel
    let onBack: () -> Void
    let onFinished: () -> Void
    /// The not-registered note's 14 pt (between footnote and subheadline), scaling with Dynamic Type.
    @ScaledMetric(relativeTo: .subheadline) private var noteSize: CGFloat = 14
    /// The "Rate" header's column: the % box, its gap and the "%" sign (88 pt at the default text size).
    @ScaledMetric(relativeTo: .subheadline) private var rateColumnWidth: CGFloat = 88
    @State private var saveFailed = false

    var body: some View {
        SetupPage(page: 2, onBack: onBack) {
            VStack(alignment: .leading, spacing: 14) {
                StepTitle(title: model.tax.taxWord, subtitle: model.tax.setupSubtitle)
                Card {
                    CardRow(minHeight: 50) {
                        Toggle(isOn: $model.notRegistered) {
                            Text(verbatim: model.tax.notRegisteredLabel)
                        }
                        .toggleStyle(CheckboxToggleStyle())
                    }
                }
                if model.notRegistered {
                    Card {
                        Text(verbatim: model.tax.notRegisteredNote)
                            .font(.system(size: noteSize))
                            .lineSpacing(3)
                            .foregroundStyle(Theme.secondaryText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(Theme.rowPadding)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 0) {
                        SectionCaption(text: String(localized: "Your prices are usually"))
                        SegmentedChoice(
                            title: String(localized: "Your prices are usually"),
                            selection: $model.amountsAre,
                            options: [
                                (AmountsAre.exclusive, model.tax.pricesPlusLabel),
                                (AmountsAre.inclusive, model.tax.pricesIncludingLabel),
                            ],
                        )
                    }
                    rates
                }
            }
        } footer: {
            MainActionButton(title: "Finish setup", missing: model.missing) {
                do {
                    try model.finish()
                    if model.missing == nil {
                        onFinished()
                    }
                } catch {
                    saveFailed = true
                }
            }
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private var rates: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: model.ratesHeading)
            Card {
                HStack {
                    Text("Name")
                    Spacer()
                    Text("Rate").frame(width: rateColumnWidth, alignment: .leading)
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.secondaryText)
                .padding(.horizontal, 14)
                .padding(.top, 10)
                .accessibilityHidden(true)
                ForEach($model.rows) { $row in
                    RateRowEditor(model: model, row: $row)
                }
                Button { model.addRate() } label: {
                    CardRow {
                        Label("Add another rate", systemImage: "plus")
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.accent)
                        Spacer()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            Footnote(text: model.tax.ratesHelp)
                .padding(.top, 6)
        }
    }
}

/// One rate: name and %, an optional second part (Canada, India) and the combined line, each row ending in a
/// full-width divider.
private struct RateRowEditor: View {
    let model: TaxStepModel
    @Binding var row: TaxStepModel.Row
    @FocusState private var focused: Bool
    @ScaledMetric(relativeTo: .subheadline) private var percentWidth: CGFloat = 72
    /// The "+ Add a second part" link's 14 pt.
    @ScaledMetric(relativeTo: .subheadline) private var linkSize: CGFloat = 14

    private static let errorInsets = EdgeInsets(
        top: 0,
        leading: Theme.rowPadding,
        bottom: 10,
        trailing: Theme.rowPadding,
    )
    private static let partInsets = EdgeInsets(top: 0, leading: 30, bottom: 10, trailing: Theme.rowPadding)

    var body: some View {
        let errors = model.errors(for: row)
        VStack(alignment: .leading, spacing: 0) {
            CardRow {
                TextField("Tax name", text: $row.input.name, prompt: Text(verbatim: model.tax.rateNamePlaceholder))
                    .fieldBox(isInvalid: errors.name != nil)
                percentField("Rate in percent", text: $row.input.percent, isInvalid: errors.percent != nil)
                if model.canRemove(row) {
                    removeButton("Remove rate") { model.remove(row) }
                }
            }
            .fieldError(text: errors.name ?? errors.percent, insets: Self.errorInsets)
            CardDivider()
            if let second = Binding($row.input.secondPart) {
                CardRow {
                    TextField("Second part name", text: second.name, prompt: Text("Name, e.g. PST"))
                        .fieldBox(isInvalid: errors.secondName != nil)
                    percentField(
                        "Second part rate in percent", text: second.percent, isInvalid: errors.secondPercent != nil,
                    )
                    removeButton("Remove second part") { model.removeSecondPart(from: row) }
                }
                .padding(.leading, 16)
                .fieldError(text: errors.secondName ?? errors.secondPercent, insets: Self.partInsets)
                CardDivider()
                if let combined = model.combined(for: row) {
                    CardRow(minHeight: 36) {
                        Text(verbatim: combined.label).foregroundStyle(Theme.secondaryText)
                        Spacer()
                        Text(verbatim: combined.percent).fontWeight(.semibold)
                    }
                    .font(.footnote)
                    .padding(.leading, 16)
                    .accessibilityElement(children: .combine)
                    CardDivider()
                }
            } else if model.tax.offersSecondPart {
                Button { model.addSecondPart(to: row) } label: {
                    CardRow(minHeight: 40) {
                        Text("+ Add a second part (e.g. PST/SGST)")
                            .font(.system(size: linkSize, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                        Spacer()
                    }
                    .padding(.leading, 16)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                CardDivider()
            }
        }
        .focused($focused)
        .onChange(of: row.input) { model.edited(row) }
        .onChange(of: focused) { _, isFocused in
            if !isFocused {
                model.left(row)
            }
        }
    }

    private func percentField(_ label: LocalizedStringKey, text: Binding<String>, isInvalid: Bool) -> some View {
        HStack(spacing: 4) {
            TextField(label, text: text, prompt: Text("Rate"))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .fieldBox(isInvalid: isInvalid)
                .frame(width: percentWidth)
            Text(verbatim: "%")
                .foregroundStyle(Theme.secondaryText)
                .accessibilityHidden(true)
        }
    }

    private func removeButton(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: "minus.circle", action: action)
            .labelStyle(.iconOnly)
            .font(.title3)
            .foregroundStyle(Theme.danger)
            .buttonStyle(.plain)
            .frame(width: 32, height: 32)
    }
}

/// The board's square checkbox for "I'm not registered for GST": the label in the text colour, the box on the
/// right.
private struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack {
                configuration.label
                Spacer()
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundStyle(configuration.isOn ? Theme.accent : Theme.secondaryText)
                    .accessibilityHidden(true)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(configuration.isOn ? .isSelected : [])
    }
}

#if DEBUG
    @MainActor private func previewTaxStep() -> some View {
        let context = AppModelContainer.preview.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        return TaxStepView(
            model: TaxStepModel(context: context, profile: profile, locale: Locale(identifier: "en_AU")),
            onBack: {},
            onFinished: {},
        )
    }

    #Preview("Tax") {
        previewTaxStep()
    }

    #Preview("Tax, dark") {
        previewTaxStep()
            .preferredColorScheme(.dark)
    }
#endif
