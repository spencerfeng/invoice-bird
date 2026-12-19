import InvoiceKit
import PhotosUI
import SwiftData
import SwiftUI

/// Your business (board BusinessProfile): the logo, the business, its address and tax ID, and payment
/// details. Edits save on ✓. With unsaved edits, Back asks before discarding them; otherwise the system's own
/// back (and swipe back) works. The logo saves as soon as it's adjusted.
struct BusinessProfileView: View {
    @State private var model: BusinessProfileModel
    @State private var choosingCountry = false
    @State private var confirmingDiscard = false
    @State private var saveFailed = false
    @Environment(\.dismiss) private var dismiss
    @FocusState private var emailFocused: Bool
    @ScaledMetric(relativeTo: .subheadline) private var labelWidth: CGFloat = 96
    @ScaledMetric(relativeTo: .subheadline) private var postcodeWidth: CGFloat = 118

    init(settings: BusinessProfile, context: ModelContext) {
        _model = State(initialValue: BusinessProfileModel(settings: settings, context: context))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                LogoRow(settings: model.settings)
                businessSection
                addressSection
                taxSection
                paymentSection
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 32)
            .readableWidth()
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.background)
        .navigationTitle("Your Business")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(model.hasChanges)
        .toolbar {
            if model.hasChanges {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Back", systemImage: "chevron.left") { confirmingDiscard = true }
                        .barButtonColour()
                        .confirmationDialog(
                            "Discard changes?",
                            isPresented: $confirmingDiscard,
                            titleVisibility: .visible,
                        ) {
                            Button("Discard changes", role: .destructive) { dismiss() }
                        } message: {
                            if model.settings.hasLogo {
                                Text("Your changes to these details won't be saved. Your logo is already saved.")
                            } else {
                                Text("Your changes to these details won't be saved.")
                            }
                        }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", systemImage: "checkmark", role: .confirm, action: save)
                    .buttonStyle(.glassProminent)
                    .disabled(!model.canSave)
            }
        }
        .onChange(of: emailFocused) { wasFocused, _ in
            if wasFocused {
                model.leftEmail()
            }
        }
        .sheet(isPresented: $choosingCountry) {
            CountryPickerView(
                countries: model.countries,
                selection: Binding { model.countryCode.nilIfBlank } set: { model.countryCode = $0 ?? "" },
                footnote: String(
                    localized: "Changing it also changes your currency for new invoices. Your rates stay as they are."
                ),
            )
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private var businessSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Business"))
            Card {
                field("Name", text: $model.name, prompt: Text("Required"))
                    .textContentType(.organizationName)
                CardDivider()
                field("Email", text: $model.email, prompt: Text("Shown on invoices"))
                    .focused($emailFocused)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: model.email) { model.emailEdited() }
                    .fieldError(text: model.emailError, insets: errorInsets)
                CardDivider()
                field("Phone", text: $model.phone, prompt: Text("Optional"))
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                CardDivider()
                field("Website", text: $model.website, prompt: Text("Optional"))
                    .keyboardType(.URL)
                    .textContentType(.URL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
            }
        }
    }

    private var addressSection: some View {
        let labels = model.addressLabels
        return VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Address"))
            Card {
                field("Street", text: $model.street, prompt: Text("Street address"))
                    .textContentType(.streetAddressLine1)
                CardDivider()
                CardRow {
                    Color.clear.frame(width: labelWidth, height: 1)
                    TextField("Address line 2", text: $model.street2, prompt: Text("Apt, suite, unit (optional)"))
                        .textContentType(.streetAddressLine2)
                }
                CardDivider()
                field(labels.city.label, text: $model.city, prompt: Text(labels.city.prompt))
                    .textContentType(.addressCity)
                CardDivider()
                HStack(spacing: 0) {
                    field(
                        "State",
                        text: $model.state,
                        prompt: model.countryCode == "AU" ? Text(verbatim: "NSW") : Text("Optional"),
                    )
                    .textContentType(.addressState)
                    Theme.line.frame(width: 1)
                    TextField(labels.postcode.label, text: $model.postcode, prompt: Text(labels.postcode.label))
                        .textContentType(.postalCode)
                        .keyboardType(.numbersAndPunctuation)
                        .font(.subheadline)
                        .padding(.horizontal, Theme.rowPadding)
                        .frame(width: postcodeWidth)
                }
                .fixedSize(horizontal: false, vertical: true)
                CardDivider()
                Button { choosingCountry = true } label: {
                    CardRow {
                        Text("Country")
                        Spacer()
                        Text(verbatim: model.countryName ?? String(localized: "Choose"))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                    .foregroundStyle(.primary)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            Footnote(
                text: String(
                    localized: "All optional. Labels follow the country, for example City, State, ZIP code in the US."
                )
            )
            .padding(.top, 6)
            .padding(.horizontal, -4)
        }
    }

    private var taxSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Tax"))
            Card {
                CardRow {
                    Text(verbatim: model.taxIDLabel).frame(width: labelWidth, alignment: .leading)
                    TextField(model.taxIDLabel, text: $model.taxID, prompt: Text("Optional"))
                        .autocorrectionDisabled()
                }
            }
            Footnote(text: String(localized: "The label follows your region: ABN, VAT number, GST number, EIN."))
                .padding(.top, 6)
                .padding(.horizontal, -4)
        }
    }

    private var paymentSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Payment details"))
            Card {
                TextField(
                    "Payment details",
                    text: $model.paymentDetails,
                    prompt: Text("Bank, account name and number"),
                    axis: .vertical,
                )
                .lineLimit(3 ... 6)
                .font(.subheadline)
                .padding(Theme.rowPadding)
            }
            Footnote(text: String(localized: "Printed on your invoices so clients know how to pay."))
                .padding(.top, 6)
                .padding(.horizontal, -4)
        }
    }

    private var errorInsets: EdgeInsets {
        EdgeInsets(
            top: 0,
            leading: Theme.rowPadding + labelWidth + Theme.rowSpacing,
            bottom: 12,
            trailing: Theme.rowPadding,
        )
    }

    private func field(_ label: LocalizedStringKey, text: Binding<String>, prompt: Text) -> some View {
        CardRow {
            Text(label).frame(width: labelWidth, alignment: .leading)
            TextField(label, text: text, prompt: prompt)
        }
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
    @MainActor private func previewBusiness() -> some View {
        let context = AppModelContainer.preview.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        return NavigationStack { BusinessProfileView(settings: profile, context: context) }
    }

    #Preview("Your business") {
        previewBusiness()
    }

    #Preview("Your business, dark") {
        previewBusiness()
            .preferredColorScheme(.dark)
    }

    #Preview("Your business, iPhone Duo unfolded", traits: .duoUnfolded) {
        previewBusiness()
            .duoUnfoldedSizeClasses()
    }
#endif
