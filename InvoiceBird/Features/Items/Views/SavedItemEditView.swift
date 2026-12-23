import InvoiceKit
import SwiftData
import SwiftUI

/// The saved item sheet (✕ / ✓): name, description, rate and its tax. Editing adds a delete button, confirmed.
struct SavedItemEditView: View {
    @State private var model: SavedItemEditModel
    @State private var confirmingDelete = false
    @State private var managingRates = false
    @State private var saveFailed = false
    @FocusState private var priceIsFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(target: SavedItemEditTarget, settings: BusinessProfile, context: ModelContext) {
        _model = State(initialValue: SavedItemEditModel(item: target.item, settings: settings, context: context))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    label
                    price
                    if !model.isNew {
                        SecondaryActionButton(title: "Delete Item", role: .destructive) { confirmingDelete = true }
                            .confirmDestructive(
                                "Delete Item",
                                isPresented: $confirmingDelete,
                                message: "Deletes this item from your saved list. Invoices that already use it stay as they are.", // swiftlint:disable:this line_length
                                action: delete,
                            )
                            .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle(model.isNew ? "New Item" : "Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .sheetActions(canConfirm: model.canSave, onCancel: { dismiss() }, onConfirm: save)
            .holdsStore()
        }
        .sheet(isPresented: $managingRates) {
            model.refreshRates()
        } content: {
            NavigationStack {
                TaxSettingsView(settings: model.settings, context: model.context)
                    .closeButtonInBar()
            }
            .tint(Theme.accent)
        }
        .onChange(of: priceIsFocused) { _, isFocused in
            if !isFocused {
                model.leftPrice()
            }
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    private var label: some View {
        Card {
            TextField("Name", text: $model.name, prompt: Text("Name"))
                .accessibilityLabel(Text("Name"))
                .font(.subheadline)
                .fontWeight(model.name.isEmpty ? .regular : .semibold)
                .padding(.vertical, 12)
                .padding(.horizontal, Theme.rowPadding)
                .frame(minHeight: 46)
            CardDivider()
            TextField(
                "Description",
                text: $model.description,
                prompt: Text("Description (optional)"),
                axis: .vertical,
            )
            .lineLimit(2 ... 6)
            .accessibilityLabel(Text("Description"))
            .font(.subheadline)
            .padding(.vertical, 12)
            .padding(.horizontal, Theme.rowPadding)
        }
    }

    private var price: some View {
        Card {
            LabeledCardRow(Text("Rate"), hidesLabelFromVoiceOver: true) {
                HStack(spacing: 8) {
                    Text(verbatim: model.currencySymbol)
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityHidden(true)
                    TextField("Rate", text: $model.unitPrice, prompt: Text(verbatim: "0.00"))
                        .fixedSize()
                        .focused($priceIsFocused)
                        .keyboardType(.decimalPad)
                        .onChange(of: model.unitPrice) { model.priceEdited() }
                        .accessibilityLabel(Text("Rate"))
                }
            }
            .fieldError(text: model.priceError, insets: EdgeInsets(
                top: 0,
                leading: Theme.rowPadding,
                bottom: 10,
                trailing: Theme.rowPadding,
            ))
            CardDivider()
            CardRow(minHeight: 50) {
                Toggle(isOn: $model.includesTax) { Text(verbatim: model.includesTaxLabel) }
                    .toggleStyle(CheckboxToggleStyle())
                    .disabled(!model.canIncludeTax)
            }
            CardDivider()
            taxRate
        }
    }

    private var taxRate: some View {
        SettingsMenuRow(title: LocalizedStringKey(model.taxWord), value: model.taxRateTitle) {
            Picker(selection: $model.taxRate) {
                ForEach(model.rates) { rate in
                    Text(verbatim: rate.choiceLabel).tag(TaxRate?.some(rate))
                }
                Text("No tax").tag(TaxRate?.none)
            } label: {
                Text(verbatim: model.taxWord)
            }
            .pickerStyle(.inline)
            .labelsHidden()
            if model.rates.isEmpty {
                Button("Manage Tax Rates") { managingRates = true }
            }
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

    private func delete() {
        do {
            try model.delete()
            dismiss()
        } catch {
            saveFailed = true
        }
    }
}

/// What the saved item sheet is open for.
enum SavedItemEditTarget: Identifiable {
    case new
    case edit(SavedItem)

    var item: SavedItem? {
        if case let .edit(item) = self {
            return item
        }
        return nil
    }

    /// Nil for a new item.
    var id: PersistentIdentifier? {
        item?.persistentModelID
    }
}

#if DEBUG
    @MainActor private func previewItem(_ name: String?) -> some View {
        // Held to the end: fetching from a store that's been freed crashes.
        let container = AppModelContainer.preview
        let context = container.mainContext
        let profile = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        let item = name.flatMap { name in SavedItem.all(in: context).first { $0.name == name } }
        return SavedItemEditView(
            target: item.map(SavedItemEditTarget.edit) ?? .new,
            settings: profile,
            context: context,
        )
        .modelContainer(container)
    }

    #Preview("Edit item") {
        previewItem("1 year web hosting")
    }

    #Preview("New item, dark") {
        previewItem(nil)
            .preferredColorScheme(.dark)
    }
#endif
