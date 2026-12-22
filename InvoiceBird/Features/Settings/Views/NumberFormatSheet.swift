import SwiftData
import SwiftUI

/// The number format sheet: prefix and next number, previewing the next invoice's. Saves only on ✓.
struct NumberFormatSheet: View {
    @State private var model: NumberFormatModel
    @State private var saveFailed = false
    @Environment(\.dismiss) private var dismiss
    @ScaledMetric(relativeTo: .subheadline) private var labelWidth: CGFloat = 110
    @Environment(\.dynamicTypeSize) private var typeSize

    init(settings: BusinessProfile, context: ModelContext) {
        _model = State(initialValue: NumberFormatModel(settings: settings, context: context))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HeadlineCard(caption: String(localized: "Next invoice"), value: model.preview, valueSize: 30)
                    VStack(alignment: .leading, spacing: 6) {
                        Card {
                            LabeledCardRow(Text("Prefix"), labelColumn: labelWidth, hidesLabelFromVoiceOver: true) {
                                TextField("Prefix", text: $model.prefix, prompt: Text(verbatim: "INV-"))
                                    .textInputAutocapitalization(.characters)
                                    .autocorrectionDisabled()
                                    .accessibilityLabel(Text("Prefix"))
                            }
                            CardDivider()
                            LabeledCardRow(
                                Text("Next number"),
                                labelColumn: labelWidth,
                                hidesLabelFromVoiceOver: true,
                            ) {
                                TextField("Next number", text: $model.nextNumber, prompt: Text(verbatim: "0001"))
                                    .keyboardType(.numberPad)
                                    .monospacedDigit()
                                    .accessibilityLabel(Text("Next number"))
                            }
                            .fieldError(text: model.error, insets: EdgeInsets(
                                top: 0,
                                leading: Theme.rowPadding
                                    + LabeledRowArrangement(typeSize, labelColumn: labelWidth).valueInset,
                                bottom: 12,
                                trailing: Theme.rowPadding,
                            ))
                        }
                        Footnote(text: model.note ?? String(
                            localized: "Leading zeros are kept. Each new invoice takes the next number."
                        ))
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
            }
            .background(Theme.background)
            .navigationTitle("Number Format")
            .navigationBarTitleDisplayMode(.inline)
            .sheetActions(canConfirm: model.error == nil, onCancel: { dismiss() }, onConfirm: save)
            .holdsStore()
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private func save() {
        do {
            try model.save()
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

#if DEBUG
    @MainActor private func previewNumberFormat() -> some View {
        let context = AppModelContainer.preview.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        return NumberFormatSheet(settings: profile, context: context)
    }

    #Preview("Number format") {
        previewNumberFormat()
    }

    #Preview("Number format, dark") {
        previewNumberFormat()
            .preferredColorScheme(.dark)
    }
#endif
