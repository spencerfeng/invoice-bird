import SwiftUI

/// Setup step 1 (boards OnboardBusiness, OnboardBusinessNumbers, OnboardBusinessError). Continue saves.
struct BusinessStepView: View {
    @Bindable var model: BusinessStepModel
    let onBack: () -> Void
    let onSaved: () -> Void

    private enum Field { case name, email, prefix, nextNumber }

    @FocusState private var focus: Field?
    @State private var choosingCountry = false
    @State private var saveFailed = false
    /// The Name and Email labels' column (96 pt at the default text size).
    @ScaledMetric(relativeTo: .subheadline) private var labelWidth: CGFloat = 96
    @Environment(\.dynamicTypeSize) private var typeSize
    private static let errorInsets = EdgeInsets(
        top: 0, leading: Theme.rowPadding, bottom: 12, trailing: Theme.rowPadding,
    )
    /// The Prefix and Next number boxes (110 pt at the default text size), capped at 260 so they fit the row at the
    /// largest text sizes.
    @ScaledMetric(relativeTo: .subheadline) private var numberBoxWidth: CGFloat = 110

    var body: some View {
        SetupPage(page: 1, onBack: onBack) {
            VStack(alignment: .leading, spacing: 16) {
                StepTitle(
                    title: String(localized: "Your Business"),
                    subtitle: String(
                        localized: "This appears at the top of every invoice. You can change it later in Settings."
                    ),
                )
                nameAndEmail
                countryAndCurrency
                Footnote(
                    text: String(
                        localized: "Filled in from your iPhone's region. Tap Country to change it. It sets your currency and the tax name." // swiftlint:disable:this line_length
                    )
                )
                invoiceNumbers
            }
        } footer: {
            MainActionButton(title: "Continue", missing: model.missing) {
                do {
                    try model.save()
                    onSaved()
                } catch {
                    saveFailed = true
                }
            }
        }
        .onChange(of: focus) { old, _ in
            if old == .email {
                model.leftEmail()
            }
            if old == .nextNumber {
                model.leftNextNumber()
            }
        }
        .saveFailedAlert(isPresented: $saveFailed)
        .sheet(isPresented: $choosingCountry) {
            CountryPickerView(
                countries: model.countries,
                selection: $model.countryCode,
                footnote: String(
                    localized: "Your country sets the currency and the tax name. You enter your own rates on the next step." // swiftlint:disable:this line_length
                ),
            )
        }
    }

    private var nameAndEmail: some View {
        Card {
            LabeledCardRow(Text("Name"), labelColumn: labelWidth, hidesLabelFromVoiceOver: true) {
                TextField("Name", text: $model.name, prompt: Text("Required"))
                    .focused($focus, equals: .name)
                    .textContentType(.organizationName)
                    .accessibilityLabel(Text("Name"))
            }
            CardDivider()
            LabeledCardRow(Text("Email"), labelColumn: labelWidth, hidesLabelFromVoiceOver: true) {
                TextField("Email", text: $model.email, prompt: Text("Optional, for client replies"))
                    .focused($focus, equals: .email)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: model.email) { model.emailEdited() }
                    .accessibilityLabel(Text("Email"))
            }
            .fieldError(
                text: model.emailError,
                insets: EdgeInsets(
                    top: 0,
                    leading: Theme.rowPadding
                        + LabeledRowArrangement(typeSize, labelColumn: labelWidth).valueInset,
                    bottom: 12,
                    trailing: Theme.rowPadding,
                ),
            )
        }
    }

    private var countryAndCurrency: some View {
        Card {
            Button { choosingCountry = true } label: {
                LabeledCardRow(Text("Country")) {
                    Group {
                        if let code = model.countryCode, let name = model.countryName {
                            Text(verbatim: CountryFlag.label(code: code, name: name))
                        } else {
                            Text("Choose country")
                        }
                    }
                    .foregroundStyle(Theme.accent)
                } accessory: {
                    Image(systemName: "chevron.right")
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityHidden(true)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            CardDivider()
            LabeledCardRow(Text("Currency")) {
                Text(verbatim: model.currencyLabel).foregroundStyle(Theme.secondaryText)
            }
            .accessibilityElement(children: .combine)
        }
    }

    private var invoiceNumbers: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Invoice numbers"))
            Card {
                LabeledCardRow(Text("Prefix"), hidesLabelFromVoiceOver: true) {
                    TextField("Prefix", text: $model.prefix, prompt: Text("None"))
                        .focused($focus, equals: .prefix)
                        .accessibilityLabel(Text("Prefix"))
                        .multilineTextAlignment(.trailing)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .fieldBox()
                        .frame(width: min(numberBoxWidth, 260))
                }
                CardDivider()
                LabeledCardRow(Text("Next number"), hidesLabelFromVoiceOver: true) {
                    TextField("Next number", text: $model.nextNumber, prompt: Text(verbatim: "0001"))
                        .focused($focus, equals: .nextNumber)
                        .accessibilityLabel(Text("Next number"))
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.numberPad)
                        .onChange(of: model.nextNumber) { model.nextNumberEdited() }
                        .fieldBox(isInvalid: model.nextNumberError != nil)
                        .frame(width: min(numberBoxWidth, 260))
                }
                .fieldError(text: model.nextNumberError, insets: Self.errorInsets)
            }
            VStack(alignment: .leading, spacing: 4) {
                Footnote(text: model.numberPreview)
                Footnote(
                    text: String(
                        localized: "Switching from another app? Enter your next number so your numbering continues. You can edit any invoice's number later." // swiftlint:disable:this line_length
                    )
                )
            }
            .padding(.top, 6)
        }
    }
}

#if DEBUG
    #Preview("Your business") {
        BusinessStepView(
            model: BusinessStepModel(
                context: AppModelContainer.preview.mainContext,
                locale: Locale(identifier: "en_AU"),
            ),
            onBack: {},
            onSaved: {},
        )
    }

    #Preview("Your business, dark") {
        BusinessStepView(
            model: BusinessStepModel(
                context: AppModelContainer.preview.mainContext,
                locale: Locale(identifier: "en_AU"),
            ),
            onBack: {},
            onSaved: {},
        )
        .preferredColorScheme(.dark)
    }
#endif
