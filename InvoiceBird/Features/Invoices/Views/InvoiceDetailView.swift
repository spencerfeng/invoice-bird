import InvoiceKit
import SwiftData
import SwiftUI

#if DEBUG
    /// The invoice in a stack, its sheets presented above it as Invoices and Clients do.
    private struct DetailPreview: View {
        let number: String
        @State private var sheets = DetailSheets()

        var body: some View {
            let context = AppModelContainer.preview.mainContext
            if
                let settings = try? BusinessProfile.current(in: context),
                let invoice = try? context.fetch(FetchDescriptor<Invoice>()).first(where: { $0.number == number })
            {
                NavigationStack {
                    InvoiceDetailView(invoice: invoice, settings: settings, context: context)
                        .yourBusinessDestination(settings, context: context)
                }
                .detailSheets(sheets, settings: settings)
                .modelContainer(AppModelContainer.preview)
            }
        }
    }

    #Preview("Sent invoice") {
        DetailPreview(number: "INV-0042")
    }

    #Preview("Sent invoice, dark") {
        DetailPreview(number: "INV-0042")
            .preferredColorScheme(.dark)
    }

    #Preview("Draft") {
        DetailPreview(number: "INV-0043")
    }

    #Preview("Sent invoice, iPhone Duo unfolded", traits: .duoUnfolded) {
        DetailPreview(number: "INV-0042")
            .duoUnfoldedSizeClasses()
    }

    #Preview("Sent invoice, iPhone Duo unfolded, dark", traits: .duoUnfolded) {
        DetailPreview(number: "INV-0042")
            .duoUnfoldedSizeClasses()
            .preferredColorScheme(.dark)
    }
#endif

/// An invoice's screen (board InvoiceDetail): summary and status, the address hint, a preview, the action buttons and
/// activity; two columns on the Duo's inner screen with the list hidden (board InvoiceWide). Edit and ⋯ sit in the bar.
struct InvoiceDetailView: View {
    @State private var model: InvoiceDetailModel
    @State private var hint: AddressHint
    @State private var showsHint: Bool
    /// Invoices and Clients (and previews) present the editors, the paid date and the full PDF, so folding the Duo
    /// doesn't close them.
    @Environment(DetailSheets.self) private var sheets: DetailSheets?
    /// Past the free plan's cap: the Premium screen's limit version instead of the editor.
    @State private var showingLimit = false
    /// The delete or void confirmation. It lives on this screen, so folding the Duo closes it unanswered (kept above
    /// the switch, its buttons did nothing).
    @State private var confirming: InvoiceAction?
    @State private var showsConfirmation = false
    @State private var actionFailed = false
    /// Delete waits until the screen has gone: reading a deleted invoice while the screen closes crashes.
    @State private var deletesOnClose = false
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    private let settings: BusinessProfile
    /// Closes the screen after a delete. Nil pops it; beside the list on the Duo the invoice is the column's root,
    /// which can't pop, so the list clears its selection.
    private let onClose: (() -> Void)?
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.displayScale) private var displayScale
    /// The screen's width, for one column or two.
    @State private var width: CGFloat = 0
    @ScaledMetric(relativeTo: .largeTitle) private var totalSize: CGFloat = 32
    @ScaledMetric(relativeTo: .subheadline) private var hintSize: CGFloat = 14

    init(invoice: Invoice, settings: BusinessProfile, context: ModelContext, onClose: (() -> Void)? = nil) {
        self.settings = settings
        self.onClose = onClose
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
            switch InvoiceDetailLayout(width: width, sizeClass: sizeClass, typeSize: typeSize) {
            case .oneColumn:
                VStack(alignment: .leading, spacing: 14) {
                    header
                    addressHintIfShown
                    pdfCard(pageWidth: InvoiceDetailLayout.pageWidth)
                    actions
                    activity
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .readableWidth()
            case .twoColumns:
                // Board InvoiceWide: summary, buttons and activity in a column as wide as the list's, the PDF beside.
                HStack(alignment: .top, spacing: InvoiceDetailLayout.gap) {
                    VStack(alignment: .leading, spacing: 14) {
                        header
                        addressHintIfShown
                        actions
                        activity
                    }
                    .frame(width: InvoiceDetailLayout.leftWidth)
                    pdfCard(pageWidth: InvoiceDetailLayout.widePageWidth)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
                .frame(maxWidth: InvoiceDetailLayout.maxWidth)
                // No minimum width: with one, the split gave a client's pushed invoice the whole screen under the list,
                // still in two columns. Without it the screen measures its column and drops to one.
                .frame(minWidth: 0, maxWidth: .infinity)
            }
        }
        // The scroll view's own width, which its content doesn't change.
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
        .background(Theme.background)
        .navigationTitle(model.invoice.number)
        .navigationBarTitleDisplayMode(.inline)
        // The system bar, as in Mail: Back, then Edit and ⋯ as separate glass buttons (decided with Spencer,
        // 2026-12-18). The number is the page's first line, so the bar hides the title; it stays for VoiceOver and the
        // back menu.
        .toolbar(removing: .title)
        .toolbar { barItems }
        .premiumLimitSheet(isPresented: $showingLimit)
        .saveFailedAlert(isPresented: $actionFailed)
        // Back from another screen or tab, the client or the business may have changed.
        .onAppear { redrawPDF() }
        .onChange(of: displayScale) { redrawPDF() }
        .onDisappear {
            // The confirmed delete, now nothing on screen reads the invoice. It only fails if the store can't save,
            // with nowhere left to report; the draft then stays.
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
                // Void's light grey is for the bar only; as text it's too faint to read.
                .foregroundStyle(model.status == .void ? Theme.secondaryText : StatusStyle.color(for: model.status))
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                // A soft status-colour fill, no outline (decided with Spencer, 2026-12-18): a 1.5 pt outline fell
                // between pixels and looked jagged.
                .background(StatusStyle.color(for: model.status).opacity(0.14), in: .capsule)
        }
    }

    /// Read live, so saving an address in Your business hides it on the way back.
    @ViewBuilder private var addressHintIfShown: some View {
        if showsHint, hint.isShown {
            addressHint
        }
    }

    private func pdfCard(pageWidth: CGFloat) -> some View {
        PDFThumbnailCard(firstPage: model.pdf?.firstPage, caption: model.previewCaption, pageWidth: pageWidth) {
            model.redrawPDF()
            if let pdf = model.pdf {
                presenter?.viewingPDF = PDFViewerRequest(pdf: pdf, title: model.invoice.number)
            }
        }
    }

    /// A card like the empty states (decided with Spencer, 2026-12-18): what's missing and a link to Your Business on
    /// this tab's stack. ✕ hides it for good, as does saving an address.
    private var addressHint: some View {
        EmptyStateCard(
            systemImage: "building.2",
            title: "Add your address",
            message: "It isn't on your invoices yet.",
            onDismiss: {
                hint.dismiss()
                withAnimation { showsHint = false }
            },
            link: { NavigationLink("Add Address", value: YourBusinessRoute()) },
        )
    }

    // MARK: Bar

    @ToolbarContentBuilder private var barItems: some ToolbarContent {
        if model.canEdit {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Edit") { openEditor(.edit(model.invoice)) }
                    .barButtonColour()
            }
            ToolbarSpacer(.fixed, placement: .topBarTrailing)
        }
        if !model.menuActions.isEmpty || model.status != .void {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    if model.status != .void {
                        Button("Send Another Way…") { request(.sendAnotherWay) }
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

    /// The PDF fails only when the invoice's currency is one this version doesn't know, like one added by a newer
    /// version on another device.
    private var pdfFailure: String {
        String(
            localized: "The PDF couldn't be made: this version of Invoice Bird doesn't support this invoice's currency. Update the app, or contact support." // swiftlint:disable:this line_length
        )
    }

    private var actions: some View {
        VStack(spacing: 10) {
            MainActionButton(
                title: "Send Invoice",
                missing: model.pdf == nil ? pdfFailure : nil,
                systemImage: "envelope",
            ) { request(.send) }
            // One under another at accessibility sizes: side by side, their names broke mid-word.
            tilesLayout {
                ActionTile(title: "Share PDF", systemImage: "square.and.arrow.up", isEnabled: model.pdf?.file != nil) {
                    request(.share)
                }
                ActionTile(title: "Duplicate", systemImage: "plus.square.on.square", isEnabled: true) {
                    if FreeInvoiceCounter.shared.allowsNewInvoice(in: context) {
                        openEditor(.duplicate(model.invoice))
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

    private var tilesLayout: AnyLayout {
        switch ListRowLayout(typeSize) {
        case .beside: AnyLayout(HStackLayout(spacing: 10))
        case .stacked: AnyLayout(VStackLayout(spacing: 10))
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

    /// Redraws the PDF, its preview page sharp for this screen.
    private func redrawPDF() {
        model.previewScale = displayScale
        model.redrawPDF()
    }

    /// Sends or shares the PDF as it is now.
    private func request(_ request: InvoiceSendFlow.Request) {
        model.redrawPDF()
        if let pdf = model.pdf {
            presenter?.send(request, invoice: model.invoice, settings: settings, pdf: pdf)
        }
    }

    /// Mark Paid asks for the date; Delete and Void are confirmed; the rest happen at once.
    private func start(_ action: InvoiceAction) {
        switch action {
        case .markPaid: presenter?.markPaid(model.invoice)
        case .delete, .void:
            confirming = action
            showsConfirmation = true
        default: run(action, at: .now)
        }
    }

    private func openEditor(_ target: InvoiceEditorTarget) {
        presenter?.invoiceEditor = target
    }

    /// Who presents this screen's sheets: Invoices or Clients, above the Duo's switch between split and stack.
    private var presenter: DetailSheets? {
        assert(sheets != nil, "An invoice's screen needs Invoices or Clients (detailSheets) to present its sheets")
        return sheets
    }

    private func run(_ action: InvoiceAction, at date: Date) {
        if action == .delete {
            deletesOnClose = true
            if let onClose {
                onClose()
            } else {
                dismiss()
            }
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
        case .markSent: String(localized: "Mark as Sent")
        case .markNotSent: String(localized: "Mark as Not Sent")
        case .markPaid: String(localized: "Mark Paid")
        case .markUnpaid: String(localized: "Mark Unpaid")
        case .delete: String(localized: "Delete Invoice")
        case .void: String(localized: "Void Invoice")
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
