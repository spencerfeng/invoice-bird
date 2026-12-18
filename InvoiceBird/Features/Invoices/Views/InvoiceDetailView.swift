import InvoiceKit
import SwiftData
import SwiftUI

// An invoice's screen (board InvoiceDetail): its summary and status, the address hint, a preview, Send invoice,
#if DEBUG
    @MainActor @ViewBuilder private func previewDetail(_ number: String) -> some View {
        let context = AppModelContainer.preview.mainContext
        if
            let settings = try? BusinessProfile.current(in: context),
            let invoice = try? context.fetch(FetchDescriptor<Invoice>()).first(where: { $0.number == number })
        {
            NavigationStack {
                InvoiceDetailView(invoice: invoice, settings: settings, context: context)
            }
            .modelContainer(AppModelContainer.preview)
        }
    }

    #Preview("Sent invoice") {
        previewDetail("INV-0042")
    }

    #Preview("Sent invoice, dark") {
        previewDetail("INV-0042")
            .preferredColorScheme(.dark)
    }

    #Preview("Draft") {
        previewDetail("INV-0043")
    }
#endif

/// Share PDF, Duplicate and the status button, and Activity. Edit and ⋯ sit in the bar. The real PDF, Send and
/// Share come in phase 9; until then the preview is drawn from the invoice and Send and Share are off.
struct InvoiceDetailView: View {
    @State private var model: InvoiceDetailModel
    @State private var hint: AddressHint
    @State private var showsHint: Bool
    @State private var editing: InvoiceEditorTarget?
    /// Past the free plan's cap: the Premium screen's limit version instead of the editor.
    @State private var showingLimit = false
    @State private var confirming: InvoiceAction?
    @State private var showsConfirmation = false
    @State private var pickingPaidDate = false
    @State private var actionFailed = false
    /// Delete waits until the screen has gone: reading a deleted invoice while the screen closes crashes.
    @State private var deletesOnClose = false
    @State private var viewingPDF = false
    /// Send invoice or Share PDF, handled by `InvoiceSendFlow`.
    @State private var sendRequest: InvoiceSendFlow.Request?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    private let settings: BusinessProfile
    @ScaledMetric(relativeTo: .largeTitle) private var totalSize: CGFloat = 32
    @ScaledMetric(relativeTo: .subheadline) private var hintSize: CGFloat = 14

    init(invoice: Invoice, settings: BusinessProfile, context: ModelContext) {
        self.settings = settings
        let hint = AddressHint(settings: settings)
        _hint = State(initialValue: hint)
        _showsHint = State(initialValue: hint.isShown)
        _model = State(initialValue: InvoiceDetailModel(
            invoice: invoice,
            settings: settings,
            context: context,
        ))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                if showsHint {
                    addressHint
                }
                PDFThumbnailCard(firstPage: model.pdf?.firstPage, caption: model.previewCaption) {
                    model.redrawPDF()
                    viewingPDF = model.pdf != nil
                }
                actions
                activity
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .background(Theme.background)
        .navigationTitle(model.invoice.number)
        .navigationBarTitleDisplayMode(.inline)
        // The system bar, as in Mail: Back, then Edit and ⋯ as separate glass buttons (decided with Spencer,
        // 2026-12-18). The number is already the page's first line, so the bar doesn't repeat it; the title stays
        // for VoiceOver and the back menu.
        .toolbar(removing: .title)
        .toolbar { barItems }
        .premiumLimitSheet(isPresented: $showingLimit)
        .sheet(item: $editing) { target in
            InvoiceEditorView(target: target, context: context, settings: settings)
                .tint(Theme.accent)
        }
        .sheet(isPresented: $pickingPaidDate) {
            MarkPaidSheet(sentAt: model.invoice.sentAt) { date in
                run(.markPaid, at: date)
            }
            .tint(Theme.accent)
        }
        .saveFailedAlert(isPresented: $actionFailed)
        // Back from another screen or tab, the client or the business may have changed.
        .onAppear { model.redrawPDF() }
        .sheet(isPresented: $viewingPDF) {
            if let pdf = model.pdf {
                PDFViewerSheet(pdf: pdf, title: model.invoice.number)
                    .tint(Theme.accent)
            }
        }
        .modifier(InvoiceSendFlow(
            invoice: model.invoice,
            settings: settings,
            pdf: model.pdf,
            request: $sendRequest,
            failed: $actionFailed,
        ))
        .onDisappear {
            // The confirmed Delete, now that nothing on screen reads the invoice. A draft's delete only fails if
            // the store can't save, which has nowhere left to report; the draft then simply stays.
            if deletesOnClose {
                try? model.perform(.delete, at: .now)
            }
        }
    }

    // MARK: Header and hint

    private var header: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: model.heading)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                Text(verbatim: model.total)
                    .font(.system(size: totalSize, weight: .bold))
                    .fontDesign(.rounded)
                    .monospacedDigit()
                Text(verbatim: model.dueLine)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            Text(verbatim: StatusStyle.title(for: model.status))
                .font(.caption.bold())
                .foregroundStyle(StatusStyle.color(for: model.status))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .overlay { Capsule().strokeBorder(StatusStyle.color(for: model.status), lineWidth: 1.5) }
        }
    }

    private var addressHint: some View {
        HStack(spacing: 10) {
            Image(systemName: "mappin")
                .font(.system(size: hintSize, weight: .semibold))
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
            // The board's "Add address" link joins in phase 10, when Settings has Your business to go to.
            Text("Your address isn't on your invoices yet.")
                .font(.system(size: hintSize))
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Dismiss", systemImage: "xmark") {
                hint.dismiss()
                withAnimation { showsHint = false }
            }
            .labelStyle(.iconOnly)
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Theme.secondaryText)
            .frame(width: 44, height: 44)
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .frame(minHeight: 48)
        .background(HintBackground(), in: .rect(cornerRadius: 14))
    }

    // MARK: Bar

    @ToolbarContentBuilder private var barItems: some ToolbarContent {
        if model.canEdit {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { editing = .edit(model.invoice) }
                    .barButtonColour()
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
        }
        if !model.menuActions.isEmpty || model.status != .void {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if model.status != .void {
                        Button("Send another way…") { request(.sendAnotherWay) }
                            .disabled(model.pdf == nil)
                    }
                    ForEach(model.menuActions, id: \.self) { action in
                        Button(role: action.isDestructive ? .destructive : nil) {
                            start(action)
                        } label: {
                            Text(action.menuTitle)
                        }
                    }
                } label: {
                    Label("More actions", systemImage: "ellipsis")
                }
                // Black like every bar button; its items take the text colour too, as on the board.
                .barButtonColour()
                // On the ⋯, so Delete and Void's confirmation opens from the button that started it.
                .confirmationDialog(
                    Text(confirming?.menuTitle ?? ""),
                    isPresented: $showsConfirmation,
                    titleVisibility: .visible,
                    presenting: confirming,
                ) { action in
                    Button(role: .destructive) { run(action, at: .now) } label: { Text(action.menuTitle) }
                } message: { action in
                    Text(verbatim: confirmationMessage(for: action))
                }
            }
        }
    }

    // MARK: Actions

    private var actions: some View {
        VStack(spacing: 10) {
            MainActionButton(
                title: "Send invoice",
                missing: model
                    .pdf == nil ? String(localized: "The PDF couldn't be made. Check the invoice's lines.") : nil,
                systemImage: "envelope",
            ) { request(.send) }
            HStack(spacing: 10) {
                ActionTile(title: "Share PDF", systemImage: "square.and.arrow.up", isEnabled: model.pdf?.file != nil) {
                    request(.share)
                }
                ActionTile(title: "Duplicate", systemImage: "plus.square.on.square", isEnabled: true) {
                    if FreeInvoiceCounter.shared.allowsNewInvoice(in: context) {
                        editing = .duplicate(model.invoice)
                    } else {
                        showingLimit = true
                    }
                }
                if let action = model.mainStatusAction {
                    ActionTile(
                        title: action.buttonTitle,
                        systemImage: action.systemImage,
                        iconColor: action == .markPaid ? StatusStyle.color(for: .paid) : Theme.accent,
                        isEnabled: true,
                    ) {
                        start(action)
                    }
                }
            }
        }
    }

    private var activity: some View {
        Card {
            VStack(alignment: .leading, spacing: 0) {
                SectionCaption(text: String(localized: "Activity"))
                    .padding(.horizontal, -4)
                ForEach(model.activity, id: \.label) { event in
                    HStack {
                        Text(verbatim: event.label)
                        Spacer()
                        Text(verbatim: event.when).foregroundStyle(Theme.secondaryText)
                    }
                    .font(.system(size: hintSize))
                    .padding(.vertical, 4)
                    .accessibilityElement(children: .combine)
                }
            }
            .padding(.vertical, 12)
            .padding(.horizontal, Theme.rowPadding)
        }
    }

    // MARK: PDF and sending

    /// Sends or shares the PDF as it is now.
    private func request(_ request: InvoiceSendFlow.Request) {
        model.redrawPDF()
        if model.pdf != nil {
            sendRequest = request
        }
    }

    /// Mark paid asks for the date; Delete and Void are confirmed; the rest happen at once.
    private func start(_ action: InvoiceAction) {
        switch action {
        case .markPaid: pickingPaidDate = true
        case .delete, .void:
            confirming = action
            showsConfirmation = true
        default: run(action, at: .now)
        }
    }

    private func run(_ action: InvoiceAction, at date: Date) {
        if action == .delete {
            deletesOnClose = true
            dismiss()
            return
        }
        do {
            try model.perform(action, at: date)
        } catch {
            actionFailed = true
        }
    }

    private func confirmationMessage(for action: InvoiceAction) -> String {
        let base = switch action {
        case .delete: String(localized: "\(model.invoice.number) will be deleted. Its number won't be used again.")
        default: String(
                localized: "\(model.invoice.number) stays in your list, marked void, and is no longer counted as owed."
            )
        }
        return [base, model.freePlanNote].compactMap(\.self).joined(separator: " ")
    }
}

/// Share PDF, Duplicate and the status button: small cards with an icon over a label.
private struct ActionTile: View {
    let title: String
    let systemImage: String
    var iconColor: Color = Theme.accent
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: systemImage)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(iconColor)
                Text(verbatim: title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.primary)
            }
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(Theme.card, in: .rect(cornerRadius: 14))
            .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line, lineWidth: 1) }
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.45)
    }
}

extension InvoiceAction {
    /// The ⋯ menu and confirmation titles.
    var menuTitle: String {
        switch self {
        case .markSent: String(localized: "Mark as sent")
        case .markNotSent: String(localized: "Mark as not sent")
        case .markPaid: String(localized: "Mark paid")
        case .markUnpaid: String(localized: "Mark unpaid")
        case .delete: String(localized: "Delete invoice")
        case .void: String(localized: "Void invoice")
        }
    }

    /// The third button's label.
    var buttonTitle: String {
        switch self {
        default: menuTitle
        }
    }

    var systemImage: String {
        switch self {
        case .markSent: "paperplane"
        case .markNotSent: "arrow.uturn.backward"
        case .markPaid: "checkmark"
        case .markUnpaid: "arrow.uturn.backward"
        case .delete: "trash"
        case .void: "nosign"
        }
    }

    var isDestructive: Bool {
        self == .delete || self == .void
    }
}

/// The address hint's tint: the accent at 10% in light mode, 14% in dark (board InvoiceDetail).
private struct HintBackground: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        Theme.accent.opacity(environment.colorScheme == .dark ? 0.14 : 0.10).resolve(in: environment)
    }
}
