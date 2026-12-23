import InvoiceKit
import SwiftData
import SwiftUI

/// The invoice sheet (board InvoiceEditor, ✕ / ✓). ✓ saves once there's a client, an item and a number; ✕ changes
/// nothing.
struct InvoiceEditorView: View {
    @State private var model: InvoiceEditorModel
    @State private var choosingClient = false
    @State private var editingItem: ItemEditTarget?
    @State private var openDate: DateRow?
    @State private var saveFailed = false
    @Environment(\.dismiss) private var dismiss
    private let settings: BusinessProfile

    private enum DateRow { case issue, due }

    init(target: InvoiceEditorTarget, context: ModelContext, settings: BusinessProfile) {
        self.settings = settings
        let model = switch target {
        case .new: InvoiceEditorModel(context: context, settings: settings, today: .now)
        case let .newFor(client): InvoiceEditorModel(context: context, settings: settings, today: .now, client: client)
        case let .edit(invoice): InvoiceEditorModel(context: context, settings: settings, invoice: invoice)
        case let .duplicate(invoice):
            InvoiceEditorModel(context: context, settings: settings, duplicating: invoice, today: .now)
        }
        _model = State(initialValue: model)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    billTo
                    details
                    if let note = model.premiumTemplateNote {
                        PremiumTemplateNote(text: note)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        SectionCaption(text: String(localized: "Amounts are"))
                        // The system's segmented control (decided with Spencer, 2026-12-19).
                        Picker("Amounts are", selection: $model.amountsAre) {
                            Text("Exclusive").tag(AmountsAre.exclusive)
                            Text("Inclusive").tag(AmountsAre.inclusive)
                            Text("No tax").tag(AmountsAre.noTax)
                        }
                        .pickerStyle(.segmented)
                    }
                    items
                    totals
                    notes
                }
                .padding(.horizontal, 16)
                .padding(.top, 4)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(Theme.background)
            .navigationTitle(model.isNew ? "New Invoice" : "Edit Invoice")
            .navigationBarTitleDisplayMode(.inline)
            .sheetActions(canConfirm: model.missing == nil, onCancel: { dismiss() }, onConfirm: save)
            .holdsStore()
        }
        .sheet(isPresented: $choosingClient) {
            InvoiceClientPicker(selection: $model.client, businessCountry: settings.countryCode)
        }
        .sheet(item: $editingItem) { target in
            if let currency = model.currency {
                ItemEditView(target: target, editor: model, currency: currency)
            }
        }
        .saveFailedAlert(isPresented: $saveFailed)
    }

    // MARK: Bill to

    private var billTo: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Bill to"))
            Button { choosingClient = true } label: {
                Card {
                    HStack(spacing: Theme.rowSpacing) {
                        if let client = model.client {
                            InitialsTile(ClientInitials.of(client.name), size: 38)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: client.name).font(.subheadline.weight(.semibold))
                                if let email = client.email {
                                    Text(verbatim: email)
                                        .font(.footnote)
                                        .foregroundStyle(Theme.secondaryText)
                                }
                            }
                        } else {
                            Text("Choose a client")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.footnote.bold())
                            .foregroundStyle(Theme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    .padding(.vertical, 12)
                    .padding(.horizontal, Theme.rowPadding)
                    .frame(minHeight: 46)
                    .contentShape(.rect)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Bill to"))
            .accessibilityValue(Text(verbatim: model.client?.name ?? String(localized: "No client chosen")))
        }
    }

    // MARK: Number, dates, template

    private var details: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                // The field carries the label for VoiceOver: a field with no prompt has none of its own.
                LabeledCardRow(Text("Number"), hidesLabelFromVoiceOver: true) {
                    TextField("Number", text: $model.number)
                        .foregroundStyle(Theme.accent)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                        .accessibilityLabel(Text("Number"))
                }
                if model.isDuplicateNumber {
                    Label("Another invoice already has this number.", systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(Color(.statusOverdue))
                        .padding(.horizontal, Theme.rowPadding)
                        .padding(.bottom, 10)
                }
            }
            CardDivider()
            dateRow(.issue, label: "Issue date", value: model.issueDate.formatted(date: .abbreviated, time: .omitted))
            if openDate == .issue {
                DatePicker("Issue date", selection: $model.issueDate, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding(.horizontal, 8)
            }
            CardDivider()
            dateRow(
                .due,
                label: "Due",
                value: String(
                    localized: "Net \(model.termsDays) · \(model.dueDate.formatted(date: .abbreviated, time: .omitted))"
                ),
            )
            if openDate == .due {
                DatePicker("Due", selection: $model.dueDate, in: model.issueDate..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .padding(.horizontal, 8)
            }
            CardDivider()
            templateRow
        }
    }

    private func dateRow(_ row: DateRow, label: LocalizedStringKey, value: String) -> some View {
        Button {
            withAnimation { openDate = openDate == row ? nil : row }
        } label: {
            LabeledCardRow(Text(label)) {
                Text(verbatim: value).foregroundStyle(Theme.accent)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text("Shows a calendar"))
    }

    private var templateRow: some View {
        Menu {
            Button { model.pick(nil) } label: {
                Label {
                    Text(verbatim: model.defaultTemplateLabel)
                } icon: {
                    if model.template == nil {
                        Image(systemName: "checkmark")
                    }
                }
            }
            ForEach(InvoiceTemplate.allCases) { template in
                Button { model.pick(template) } label: {
                    Label {
                        if model.showsPremiumBadge(on: template) {
                            Text("\(template.name)  ★ Premium", comment: "A Premium template in the Template menu")
                        } else {
                            Text(verbatim: template.name)
                        }
                    } icon: {
                        if model.template == template {
                            Image(systemName: "checkmark")
                        }
                    }
                }
            }
        } label: {
            LabeledCardRow(Text("Template").foregroundStyle(Color.primary)) {
                Text(verbatim: model.templateLabel)
            } accessory: {
                Image(systemName: "chevron.up.chevron.down")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Theme.accent)
            .contentShape(.rect)
        }
    }

    private var notes: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Notes"))
            TextField(
                "Notes",
                text: $model.notes,
                prompt: Text("Thanks for your business. Payment by bank transfer."),
                axis: .vertical,
            )
            .lineLimit(2 ... 8)
            .accessibilityLabel(Text("Notes"))
            .font(.subheadline)
            .padding(.vertical, 12)
            .padding(.horizontal, Theme.rowPadding)
            .background(Theme.card, in: .rect(cornerRadius: Theme.cardCornerRadius))
            .overlay {
                RoundedRectangle(cornerRadius: Theme.cardCornerRadius).strokeBorder(Theme.line, lineWidth: 1)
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
}

private extension InvoiceEditorView {
    // MARK: Items and totals

    var items: some View {
        VStack(alignment: .leading, spacing: 0) {
            SectionCaption(text: String(localized: "Items"))
            Card {
                ForEach(Array(model.lines.enumerated()), id: \.element.id) { index, line in
                    itemRow(line, index: index)
                    CardDivider()
                }
                Button { editingItem = .new } label: {
                    CardRow {
                        Label("Add Item", systemImage: "plus")
                            .fontWeight(.semibold)
                            .foregroundStyle(Theme.accent)
                        Spacer()
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
            }
        }
    }

    func itemRow(_ line: InvoiceEditorModel.Line, index: Int) -> some View {
        let isFirst = index == 0
        let isLast = index == model.lines.count - 1
        return Button { editingItem = .edit(line) } label: {
            HStack(alignment: .top, spacing: Theme.rowSpacing) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: line.label.title)
                        .font(.subheadline.weight(.medium))
                    if let detail = line.label.detail {
                        Text(verbatim: detail)
                            .font(.footnote)
                            .foregroundStyle(Theme.secondaryText)
                    }
                    Text(verbatim: model.caption(for: line))
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                .multilineTextAlignment(.leading)
                Spacer()
                Text(verbatim: model.amountText(for: line))
                    .font(.subheadline.weight(.semibold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
            }
            .padding(.vertical, 12)
            .padding(.horizontal, Theme.rowPadding)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .contextMenu {
            if !isFirst {
                Button("Move Up", systemImage: "arrow.up") { move(index, by: -1) }
            }
            if !isLast {
                Button("Move Down", systemImage: "arrow.down") { move(index, by: 1) }
            }
            Button("Delete", systemImage: "trash", role: .destructive) { delete(index) }
        }
        .accessibilityElement(children: .combine)
        .accessibilityActions {
            // Only the moves that can happen: none up from the first line, none down from the last.
            if !isFirst {
                Button("Move Up") { move(index, by: -1) }
            }
            if !isLast {
                Button("Move Down") { move(index, by: 1) }
            }
            Button("Delete") { delete(index) }
        }
    }

    func move(_ index: Int, by step: Int) {
        withAnimation {
            model.moveLines(fromOffsets: IndexSet(integer: index), toOffset: step > 0 ? index + 2 : index - 1)
        }
    }

    func delete(_ index: Int) {
        withAnimation { model.deleteLines(atOffsets: IndexSet(integer: index)) }
    }

    @ViewBuilder var totals: some View {
        if let summary = model.summary() {
            Card {
                totalRow(String(localized: "Subtotal"), summary.subtotal)
                ForEach(summary.taxRows, id: \.label) { row in
                    CardDivider()
                    totalRow(row.label, row.amount)
                }
                CardDivider()
                LabeledCardRow(Text("Total due"), minHeight: 52, font: .body.bold()) {
                    Text(verbatim: summary.total)
                        .fontDesign(.rounded)
                        .monospacedDigit()
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    func totalRow(_ label: String, _ amount: String) -> some View {
        LabeledCardRow(Text(verbatim: label)) {
            Text(verbatim: amount)
                .fontDesign(.rounded)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

/// The board's note after picking a Premium template on the free plan.
private struct PremiumTemplateNote: View {
    let text: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Text(verbatim: text)
            .font(.subheadline)
            .padding(.vertical, 10)
            .padding(.horizontal, Theme.rowPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.accent.opacity(colorScheme == .dark ? 0.14 : 0.10), in: .rect(cornerRadius: 14))
            .onAppear {
                // It appears after a menu choice, away from VoiceOver's focus, so it's read out.
                AccessibilityNotification.Announcement(text).post()
            }
            .onChange(of: text) { _, newText in
                AccessibilityNotification.Announcement(newText).post()
            }
    }
}

#if DEBUG
    @MainActor private func previewEditor(editing: Bool) -> some View {
        let container = AppModelContainer.preview
        let context = container.mainContext
        let settings = (try? BusinessProfile.current(in: context)) ?? BusinessProfile(name: "Preview")
        let draft = try? context.fetch(FetchDescriptor<Invoice>()).first { $0.sentAt == nil }
        return InvoiceEditorView(
            target: editing ? draft.map(InvoiceEditorTarget.edit) ?? .new : .new,
            context: context,
            settings: settings,
        )
        .modelContainer(container)
    }

    #Preview("New invoice") {
        previewEditor(editing: false)
    }

    #Preview("New invoice, dark") {
        previewEditor(editing: false)
            .preferredColorScheme(.dark)
    }

    #Preview("Edit invoice, dark") {
        previewEditor(editing: true)
            .preferredColorScheme(.dark)
    }

    #Preview("Edit invoice") {
        previewEditor(editing: true)
    }
#endif
