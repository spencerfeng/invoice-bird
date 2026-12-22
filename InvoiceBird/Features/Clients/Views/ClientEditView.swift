import InvoiceKit
import SwiftData
import SwiftUI

/// The client sheet (board ClientEdit): ✕ / ✓, saves only on ✓, only Company required. Editing adds delete, archive or
/// unarchive at the bottom.
struct ClientEditView: View {
    @State private var model: ClientEditModel
    @State private var choosingCountry = false
    @State private var confirming: ClientActionRequest?
    @State private var saveFailed = false
    @Environment(\.dismiss) private var dismiss
    @FocusState private var emailFocused: Bool
    @ScaledMetric(relativeTo: .subheadline) private var labelWidth: CGFloat = 96
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var postcodeWidth: CGFloat = 118
    /// Told about the saved client, e.g. so a new invoice can bill a client added from its picker.
    private let onSaved: (Client) -> Void
    /// Asks for the delete instead of doing it, so the client's screen closes first: a screen showing a deleted client
    /// can crash SwiftData.
    private let onDelete: (() -> Void)?
    init(
        target: ClientEditTarget,
        context: ModelContext,
        businessCountry: String,
        onSaved: @escaping (Client) -> Void = { _ in },
        onDelete: (() -> Void)? = nil,
    ) {
        self.onSaved = onSaved
        self.onDelete = onDelete
        _model = State(initialValue: ClientEditModel(
            context: context,
            client: target.client,
            businessCountry: businessCountry,
        ))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    clientSection
                    addressSection
                    moreSection
                    Footnote(
                        text: String(
                            localized: "Only Company is required. Email can wait until you send, so you can add a client quickly from inside a new invoice." // swiftlint:disable:this line_length
                        )
                    )
                    .padding(.horizontal, -4)
                    if let removal = model.removal {
                        removeButton(removal)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 32)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle(model.isNew ? "New Client" : "Edit Client")
            .navigationBarTitleDisplayMode(.inline)
            .sheetActions(canConfirm: model.canSave, onCancel: { dismiss() }, onConfirm: save)
            .holdsStore()
        }
        .onChange(of: emailFocused) { wasFocused, _ in
            if wasFocused {
                model.leftEmail()
            }
        }
        .sheet(isPresented: $choosingCountry) {
            CountryPickerView(
                countries: model.countries,
                selection: $model.countryCode,
                footnote: String(
                    localized: "Where the client is. Their country is left off the PDF when it matches your own."
                ),
                showsCurrency: false,
            )
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private var clientSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Client"))
            Card {
                field("Company", text: $model.company, prompt: Text("Required"))
                    .textContentType(.organizationName)
                CardDivider()
                field("Contact", text: $model.contact, prompt: Text("Optional"))
                    .textContentType(.name)
                CardDivider()
                field("Email", text: $model.email, prompt: Text("Needed to send"))
                    .focused($emailFocused)
                    .keyboardType(.emailAddress)
                    .textContentType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .onChange(of: model.email) { model.emailEdited() }
                    .fieldError(text: model.emailError, insets: EdgeInsets(
                        top: 0,
                        leading: Theme.rowPadding + arrangement.valueInset,
                        bottom: 12,
                        trailing: Theme.rowPadding,
                    ))
                CardDivider()
                field("Phone", text: $model.phone, prompt: Text("Optional"))
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
            }
        }
    }

    private var addressSection: some View {
        let labels = model.addressLabels
        return VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Billing address"))
            Card {
                field("Street", text: $model.street, prompt: Text("Street address"))
                    .textContentType(.streetAddressLine1)
                CardDivider()
                CardRow {
                    if let width = arrangement.labelWidth {
                        Color.clear.frame(width: width, height: 1)
                    }
                    TextField("Address line 2", text: $model.street2, prompt: Text("Apt, suite, unit (optional)"))
                        .textContentType(.streetAddressLine2)
                        .accessibilityLabel(Text("Address line 2"))
                }
                CardDivider()
                field(labels.city.label, text: $model.city, prompt: Text(labels.city.prompt))
                    .textContentType(.addressCity)
                CardDivider()
                stateAndPostcode(labels)
                CardDivider()
                Button { choosingCountry = true } label: {
                    LabeledCardRow(Text("Country")) {
                        Text(verbatim: model.countryName ?? String(localized: "Choose"))
                            .foregroundStyle(Theme.secondaryText)
                    } accessory: {
                        Image(systemName: "chevron.right")
                            .font(.footnote.bold())
                            .foregroundStyle(Theme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
            Footnote(
                text: String(localized: "Country starts as yours. It is left off the PDF when it matches your own.")
            )
            .padding(.top, 6)
            .padding(.horizontal, -4)
        }
    }

    private var moreSection: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "More"))
            Card {
                field(
                    "Tax ID",
                    text: $model.taxID,
                    prompt: Text(
                        "\(CountryTax(countryCode: model.countryCode ?? "").taxIDLabel), optional",
                        comment: "The client's tax ID placeholder, e.g. \"ABN, optional\"",
                    ),
                )
                CardDivider()
                field("Notes", text: $model.notes, prompt: Text("Private, not on the PDF"))
            }
        }
    }

    private func field(_ label: LocalizedStringKey, text: Binding<String>, prompt: Text) -> some View {
        // The field carries the label for VoiceOver, so it isn't read twice.
        LabeledCardRow(Text(label), labelColumn: labelWidth, hidesLabelFromVoiceOver: true) {
            TextField(label, text: text, prompt: prompt)
                .accessibilityLabel(Text(label))
        }
    }

    private var arrangement: LabeledRowArrangement {
        LabeledRowArrangement(typeSize, labelColumn: labelWidth)
    }

    /// Side by side at standard sizes; at accessibility sizes the postcode gets a row and label of its own.
    @ViewBuilder private func stateAndPostcode(_ labels: AddressLabels) -> some View {
        let state = field(
            "State",
            text: $model.state,
            prompt: model.countryCode == "AU" ? Text(verbatim: "NSW") : Text("Optional"),
        )
        .textContentType(.addressState)
        if arrangement.isStacked {
            state
            CardDivider()
            field(labels.postcode.label, text: $model.postcode, prompt: Text("Optional"))
                .textContentType(.postalCode)
                .keyboardType(.numbersAndPunctuation)
        } else {
            HStack(spacing: 0) {
                state
                Theme.line.frame(width: 1)
                TextField(labels.postcode.label, text: $model.postcode, prompt: Text(labels.postcode.label))
                    .textContentType(.postalCode)
                    .keyboardType(.numbersAndPunctuation)
                    .font(.subheadline)
                    .padding(.horizontal, Theme.rowPadding)
                    .frame(width: postcodeWidth)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder private func removeButton(_ removal: Client.ListAction) -> some View {
        if removal.needsConfirmation, let client = model.client {
            SecondaryActionButton(verbatim: removal.title, role: .destructive) {
                confirming = ClientActionRequest(client: client) { _ in try remove(removal) }
            }
            // On the button, so the dialog opens next to it.
            .confirmClientAction($confirming) { dismiss() }
        } else {
            SecondaryActionButton(verbatim: removal.title) {
                do {
                    try remove(removal)
                    dismiss()
                } catch {
                    saveFailed = true
                }
            }
        }
    }

    private func remove(_ removal: Client.ListAction) throws {
        if removal == .delete, let onDelete {
            onDelete()
        } else {
            try model.remove()
        }
    }

    private func save() {
        do {
            try onSaved(model.save())
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

extension AddressLabels.City {
    var label: LocalizedStringKey {
        switch self {
        case .suburb: "Suburb"
        case .city: "City"
        case .town: "Town"
        }
    }

    var prompt: LocalizedStringKey {
        switch self {
        case .suburb: "Suburb or city"
        case .city: "City"
        case .town: "Town or city"
        }
    }
}

extension AddressLabels.Postcode {
    var label: LocalizedStringKey {
        switch self {
        case .postcode: "Postcode"
        case .zipCode: "ZIP code"
        }
    }
}

#if DEBUG
    @MainActor private func previewSheet(editing name: String? = nil) -> some View {
        let container = AppModelContainer.preview
        let client = name.flatMap { name in try? container.mainContext.fetch(Client.active).first { $0.name == name } }
        return ClientEditView(
            target: client.map(ClientEditTarget.edit) ?? .new,
            context: container.mainContext,
            businessCountry: "AU",
        )
        .modelContainer(container)
    }

    #Preview("New client") {
        previewSheet()
    }

    #Preview("New client, dark") {
        previewSheet()
            .preferredColorScheme(.dark)
    }

    #Preview("Edit client") {
        previewSheet(editing: "Harbor & Pine")
    }

    #Preview("Edit client, dark") {
        previewSheet(editing: "Harbor & Pine")
            .preferredColorScheme(.dark)
    }
#endif
