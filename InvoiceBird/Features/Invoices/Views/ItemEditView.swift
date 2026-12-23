import InvoiceKit
import SwiftUI

/// The item sheet (board ItemEdit, QuickBooks' wording, ✕ / ✓): saved items, name, description, quantity, rate
/// (the price of one) and tax, with amounts as you type. Editing adds a delete button.
struct ItemEditView: View {
    @State private var model: ItemEditModel
    @State private var managingRates = false
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focus: Field?
    private let editor: InvoiceEditorModel
    private let lineID: InvoiceEditorModel.Line.ID?
    /// "$0.00", shown until the quantity and price make sense.
    private let zero: String

    private enum Field { case name, quantity, price }

    /// The quantity controls grow with the text size (44 × 34 pt buttons, a 64 pt field at the default size).
    @ScaledMetric(relativeTo: .body) private var stepWidth: CGFloat = 44
    @ScaledMetric(relativeTo: .body) private var stepHeight: CGFloat = 34
    @ScaledMetric(relativeTo: .body) private var quantityWidth: CGFloat = 64

    init(target: ItemEditTarget, editor: InvoiceEditorModel, currency: Currency) {
        self.editor = editor
        lineID = target.line?.id
        zero = Money.zero(currency).text()
        _model = State(initialValue: ItemEditModel(
            line: target.line,
            rates: editor.taxRates,
            defaultRate: editor.defaultTaxRate,
            savedItems: target.line == nil ? editor.savedItems : [],
            amountsAre: editor.amountsAre,
            currency: currency,
        ))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    let recent = model.recentItems
                    if !recent.isEmpty {
                        RecentItemChips(items: recent) { model.use($0) }
                    }
                    label
                    numbers
                    if model.showsTaxRates {
                        rates
                    }
                    amounts
                    if let lineID {
                        SecondaryActionButton(title: "Delete Item", role: .destructive) {
                            editor.deleteLine(id: lineID)
                            dismiss()
                        }
                        .padding(.top, 8)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle(model.isNew ? "Add Item" : "Edit Item")
            .navigationBarTitleDisplayMode(.inline)
            .sheetActions(confirmTitle: model.isNew ? "Add" : "Save", canConfirm: model.makeLine() != nil) {
                dismiss()
            } onConfirm: {
                if let line = model.makeLine() {
                    editor.upsert(line, pricedAs: model.amountsAre)
                    dismiss()
                }
            }
        }
        .sheet(isPresented: $managingRates) {
            model.refresh(rates: editor.taxRates)
        } content: {
            NavigationStack {
                TaxSettingsView(settings: editor.settings, context: editor.context)
                    .closeButtonInBar()
            }
            .tint(Theme.accent)
        }
        .onChange(of: focus) { old, _ in
            if old == .quantity {
                model.leftQuantity()
            }
            if old == .price {
                model.leftPrice()
            }
        }
    }

    /// Either one is enough: an item without a name goes by its description.
    private var label: some View {
        Card {
            TextField("Name", text: $model.name, prompt: Text("Name"))
                .accessibilityLabel(Text("Name"))
                .focused($focus, equals: .name)
                .font(.subheadline)
                .fontWeight(model.name.isEmpty ? .regular : .semibold)
                .padding(.vertical, 12)
                .padding(.horizontal, Theme.rowPadding)
                .frame(minHeight: 46)
            CardDivider()
            let suggestions = model.suggestions
            if !suggestions.isEmpty {
                ItemSuggestions(suggestions: suggestions) {
                    model.use($0)
                    focus = nil
                }
                CardDivider()
            }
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

    private var numbers: some View {
        Card {
            LabeledCardRow(Text("Quantity"), hidesLabelFromVoiceOver: true) {
                HStack(spacing: 4) {
                    stepButton("Decrease quantity", "minus", enabled: model.canDecrease) { model.decrease() }
                    TextField("Quantity", text: $model.quantity)
                        .focused($focus, equals: .quantity)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.center)
                        .fontWeight(.semibold)
                        .fontDesign(.rounded)
                        .frame(minWidth: 40, maxWidth: quantityWidth)
                        .onChange(of: model.quantity) { model.quantityEdited() }
                        .accessibilityLabel(Text("Quantity"))
                    stepButton("Increase quantity", "plus", enabled: true) { model.increase() }
                }
            }
            .fieldError(text: model.quantityError, insets: Self.errorInsets)
            CardDivider()
            LabeledCardRow(Text("Rate"), hidesLabelFromVoiceOver: true) {
                HStack(spacing: 8) {
                    Text(verbatim: model.currencySymbol)
                        .foregroundStyle(Theme.secondaryText)
                        .accessibilityHidden(true)
                    TextField("Rate", text: $model.unitPrice, prompt: Text(verbatim: "0.00"))
                        .fixedSize()
                        .focused($focus, equals: .price)
                        .keyboardType(.decimalPad)
                        .onChange(of: model.unitPrice) { model.priceEdited() }
                        .accessibilityLabel(Text("Rate"))
                }
            }
            .fieldError(text: model.priceError, insets: Self.errorInsets)
        }
    }

    private static let errorInsets = EdgeInsets(
        top: 0,
        leading: Theme.rowPadding,
        bottom: 10,
        trailing: Theme.rowPadding,
    )

    private func stepButton(
        _ label: LocalizedStringKey,
        _ symbol: String,
        enabled: Bool,
        action: @escaping () -> Void,
    ) -> some View {
        Button(action: action) {
            Label(label, systemImage: symbol)
                .labelStyle(.iconOnly)
                .font(.body.weight(.semibold))
                .frame(width: stepWidth, height: stepHeight)
                .background(Theme.field, in: .rect(cornerRadius: 8))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }

    private var rates: some View {
        VStack(alignment: .leading, spacing: 0) {
            // The country's tax word, as QuickBooks names its tax column; "Tax rate" would clash with the item's rate.
            SectionCaption(text: editor.taxWord)
            Card {
                if let label = model.sentTaxLabel {
                    taxChoice(Text(verbatim: label), isPicked: model.isSentTaxPicked) { model.pickSentTax() }
                    CardDivider()
                }
                ForEach(model.rates) { rate in
                    taxChoice(Text(verbatim: rate.choiceLabel), isPicked: model.isPicked(rate)) {
                        model.taxRate = rate
                    }
                    CardDivider()
                }
                taxChoice(Text("No tax"), isPicked: model.isPicked(nil)) { model.taxRate = nil }
                CardDivider()
                Button { managingRates = true } label: {
                    CardRow {
                        Text("Manage Tax Rates")
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.accent)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.bold())
                            .foregroundStyle(Theme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// A row that picks a tax, ticked when picked.
    private func taxChoice(_ label: Text, isPicked: Bool, pick: @escaping () -> Void) -> some View {
        Button(action: pick) {
            CardRow {
                label
                Spacer()
                if isPicked {
                    Image(systemName: "checkmark")
                        .font(.subheadline.bold())
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isPicked ? .isSelected : [])
    }

    private var amounts: some View {
        let amounts = model.amounts
        return Card {
            VStack(spacing: 6) {
                amountRow(model.netLabel, amounts?.net ?? zero)
                if let label = amounts?.taxLabel {
                    amountRow(label, amounts?.tax ?? zero)
                }
                Theme.line.frame(height: 1).padding(.top, 2)
                HStack {
                    Text("Line total")
                    Spacer()
                    Text(verbatim: amounts?.total ?? zero)
                        .fontDesign(.rounded)
                        .monospacedDigit()
                }
                .font(.body.bold())
                .padding(.top, 2)
                .accessibilityElement(children: .combine)
            }
            .padding(.vertical, 12)
            .padding(.horizontal, Theme.rowPadding)
        }
    }

    private func amountRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(verbatim: label)
            Spacer()
            Text(verbatim: value).monospacedDigit()
        }
        .font(.subheadline)
        .foregroundStyle(Theme.secondaryText)
        .accessibilityElement(children: .combine)
    }
}

/// The saved items used last, as chips above the name: tap one to fill in the sheet.
private struct RecentItemChips: View {
    let items: [SavedItem]
    let onPick: (SavedItem) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(items) { item in
                    Button { onPick(item) } label: {
                        Text(verbatim: item.label.title)
                            .font(.footnote.weight(.medium))
                            .lineLimit(1)
                            .padding(.horizontal, 12)
                            .frame(minHeight: 34)
                            .background(Theme.card, in: .capsule)
                            .overlay { Capsule().strokeBorder(Theme.line, lineWidth: 1) }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text("Recent items"))
    }
}

#if DEBUG
    @MainActor @ViewBuilder private func previewItem() -> some View {
        let context = AppModelContainer.preview.mainContext
        if
            let settings = try? BusinessProfile.current(in: context),
            let currency = Currency(code: settings.currencyCode)
        {
            ItemEditView(
                target: .new,
                editor: InvoiceEditorModel(context: context, settings: settings, today: .now),
                currency: currency,
            )
            .modelContainer(AppModelContainer.preview)
        }
    }

    #Preview("Add item") {
        previewItem()
    }

    #Preview("Add item, dark") {
        previewItem()
            .preferredColorScheme(.dark)
    }
#endif
