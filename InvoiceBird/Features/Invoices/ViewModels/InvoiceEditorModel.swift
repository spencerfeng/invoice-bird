import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The invoice sheet (board InvoiceEditor, ✕ / ✓). Nothing changes until ✓ saves without errors: a new invoice shows
/// the next number but takes it, and counts on the free plan, only then (decided
/// 2026-12-13).
@Observable
@MainActor
final class InvoiceEditorModel {
    /// One line as edited here; it becomes a `LineItem` only on save.
    struct Line: Identifiable, Equatable {
        var id = UUID()
        /// Empty on an item without one.
        var name: String
        var description: String
        var quantity: Decimal
        var unitPrice: Decimal
        /// What was typed, while `unitPrice` is converted from it for another Amounts are; nil when it's as typed.
        /// Never stored.
        var typedPrice: TypedPrice?
        private var pickedRate: TaxRate?

        /// Nil is no tax. A rate only unsaved lines use can be deleted from the item sheet's tax settings, which leaves
        /// no tax.
        var taxRate: TaxRate? {
            get { pickedRate.unlessGone }
            set { pickedRate = newValue }
        }

        /// Whether its tax was chosen, or at least shown: not on one added while the invoice was No tax, which hides
        /// it,
        /// or with no rates to pick from. Only matters to the saved item made from it.
        var saysTax = true

        /// What the item was sent with; nil on a draft, and for an item added since or sent without tax.
        var sentTax: SentTax?
        /// Whether the item still has it, until another tax is picked.
        var keepsSentTax = false

        /// The tax the line charges: as sent, or its rate as it is now.
        var taxParts: TaxRateParts? {
            keepsSentTax ? sentTax?.parts : taxRate?.parts
        }

        /// The name and description as they're shown.
        var label: ItemLabel {
            ItemLabel(name: name, description: description)
        }

        init(
            id: UUID = UUID(),
            name: String = "",
            description: String,
            quantity: Decimal,
            unitPrice: Decimal,
            taxRate: TaxRate?,
        ) {
            self.id = id
            self.name = name
            self.description = description
            self.quantity = quantity
            self.unitPrice = unitPrice
            pickedRate = taxRate
        }

        /// A stored line, to edit or to start a new one from.
        init(item: LineItem) {
            self.init(
                name: item.name,
                description: item.itemDescription,
                quantity: item.quantity,
                unitPrice: item.unitPrice,
                taxRate: item.taxRate,
            )
        }

        /// A stored line to edit, which on a sent invoice keeps its frozen tax (none is no tax, whatever its rate).
        init(editing item: LineItem) {
            self.init(item: item)
            guard item.isFrozen else { return }
            if let parts = item.frozenTaxParts {
                sentTax = SentTax(rate: item.taxRate, parts: parts)
                keepsSentTax = true
            } else {
                taxRate = nil
            }
        }

        /// Same values, and the very same rate. Not `typedPrice`, which is never saved.
        static func == (lhs: Line, rhs: Line) -> Bool {
            lhs.id == rhs.id && lhs.name == rhs.name && lhs.description == rhs.description
                && lhs.quantity == rhs.quantity && lhs.unitPrice == rhs.unitPrice && lhs.taxRate === rhs.taxRate
                && lhs.keepsSentTax == rhs.keepsSentTax
        }
    }

    var client: Client?
    var lines: [Line] = []
    var number: String
    /// Moving the issue date moves the due date with it, keeping the same terms.
    var issueDate: Date {
        didSet {
            let terms = PaymentTerms.days(issued: oldValue, due: dueDate, calendar: calendar)
            dueDate = PaymentTerms.dueDate(issued: issueDate, days: terms, calendar: calendar)
        }
    }

    var dueDate: Date
    /// Switching it converts the lines' prices, so totals stay.
    var amountsAre: AmountsAre {
        didSet { convertPrices(from: oldValue) }
    }

    var notes = ""
    /// This invoice's own template; nil follows Settings.
    private(set) var template: InvoiceTemplate?
    /// Shown after picking a Premium template on the free plan, which leaves the template as it was.
    private(set) var premiumTemplateNote: String?

    let isNew: Bool
    /// The invoice's currency: Settings' for a new one, the original's for a duplicate or an edit.
    private(set) var currencyCode: String
    /// What an edited invoice looked like when the editor opened, so ✓ with no changes leaves it untouched.
    private var opened: Snapshot?
    /// The draft being edited; nil for a new invoice until ✓ creates it.
    let invoice: Invoice?
    let context: ModelContext
    let settings: BusinessProfile
    private let calendar: Calendar
    /// The lines there when the editor opened, an original's included, which ✓ never adds to the saved items.
    private(set) var startingLines: Set<Line.ID> = []
    /// Every other invoice's number, for the duplicate warning.
    private let otherNumbers: [String]

    /// A new invoice; `client` pre-fills Bill to (New Invoice for This Client).
    init(
        context: ModelContext,
        settings: BusinessProfile,
        today: Date,
        calendar: Calendar = .current,
        client: Client? = nil,
    ) {
        self.context = context
        self.settings = settings
        self.calendar = calendar
        invoice = nil
        isNew = true
        currencyCode = settings.currencyCode
        otherNumbers = Self.numbers(in: context, except: nil)
        number = InvoiceNumbering(prefix: settings.numberPrefix, nextNumber: settings.nextInvoiceNumber)?
            .numberForNewInvoice(existing: otherNumbers) ?? ""
        issueDate = today
        dueDate = PaymentTerms.dueDate(issued: today, days: settings.defaultTermsDays, calendar: calendar)
        amountsAre = settings.notRegistered ? .noTax : settings.defaultAmountsAre
        notes = Self.latestNotes(in: context)
        self.client = client
    }

    /// The line above ✓ saying what's still needed; nil when it can save.
    var missing: String? {
        if client == nil {
            return String(localized: "Choose who to bill.")
        }
        if lines.isEmpty {
            return String(localized: "Add an item.")
        }
        if number.trimmingCharacters(in: .whitespaces).isEmpty {
            return String(localized: "Enter an invoice number.")
        }
        return nil
    }

    /// Duplicate: a new invoice from `original` (client, lines, tax treatment, template, notes) with the next number
    /// and today's dates. Nothing is created or counted until ✓.
    convenience init(
        context: ModelContext,
        settings: BusinessProfile,
        duplicating original: Invoice,
        today: Date,
        calendar: Calendar = .current,
    ) {
        self.init(context: context, settings: settings, today: today, calendar: calendar)
        client = original.client
        currencyCode = original.currencyCode
        // Before the lines, or the switch would convert their prices.
        amountsAre = original.amountsAre
        lines = original.sortedItems.map(Line.init(item:))
        startingLines = Set(lines.map(\.id))
        template = original.templateID.map(InvoiceTemplate.init(id:))
        notes = original.notes
    }

    /// Edits a draft or sent invoice (which stays sent); nothing changes on it until ✓.
    init(context: ModelContext, settings: BusinessProfile, invoice: Invoice, calendar: Calendar = .current) {
        self.context = context
        self.settings = settings
        self.calendar = calendar
        self.invoice = invoice
        isNew = false
        currencyCode = invoice.currencyCode
        otherNumbers = Self.numbers(in: context, except: invoice)
        client = invoice.client
        number = invoice.number
        issueDate = invoice.issueDate
        dueDate = invoice.dueDate
        amountsAre = invoice.amountsAre
        notes = invoice.notes
        template = invoice.templateID.map(InvoiceTemplate.init(id:))
        lines = invoice.sortedItems.map(Line.init(editing:))
        startingLines = Set(lines.map(\.id))
        opened = snapshot
    }

    /// The days from issue to due date.
    var termsDays: Int {
        PaymentTerms.days(issued: issueDate, due: dueDate, calendar: calendar)
    }

    enum SaveError: Error, Equatable {
        /// ✓ was tapped while something is missing; the button is off then, so this is a programming error.
        case incomplete
    }

    /// ✓: creates the draft or saves the edit. The number is taken now, so the stored next number moves past it.
    @discardableResult
    func save(now: Date = .now) throws -> Invoice {
        guard missing == nil else { throw SaveError.incomplete }
        // Nothing changed: leave it alone, so a sent invoice doesn't show Edited.
        if let invoice, snapshot == opened {
            return invoice
        }
        let target = invoice ?? {
            let new = Invoice(number: "", currencyCode: currencyCode, issueDate: issueDate, dueDate: dueDate)
            new.createdAt = now
            context.insert(new)
            return new
        }()
        target.updatedAt = now
        target.renumber(to: number.trimmingCharacters(in: .whitespaces), settings: settings)
        apply(to: target)
        saveNewItems(now: now)
        // A sent invoice stays sent; what was sent is now the edited version. `apply` did each line's tax.
        if target.sentAt != nil {
            target.freezeSentDetails(settings: settings)
        }
        // Undone if it fails, or a later save would keep an invoice the user was told wasn't saved, twice after a
        // retry.
        try context.saveOrRollback()
        // Counted once it exists (DESIGN.md, Free and Premium): + and Duplicate, never an edit.
        if invoice == nil {
            counter.record(target)
        }
        return target
    }

    private func apply(to invoice: Invoice) {
        invoice.client = client
        invoice.issueDate = issueDate
        invoice.dueDate = dueDate
        invoice.amountsAre = amountsAre
        invoice.notes = notes
        invoice.templateID = template?.id
        for old in invoice.items ?? [] {
            context.delete(old)
        }
        invoice.items = []
        for line in lines {
            let item = LineItem(
                name: line.name,
                itemDescription: line.description,
                quantity: line.quantity,
                unitPrice: line.unitPrice,
                taxRate: line.taxRate,
            )
            invoice.addLine(item)
            if line.keepsSentTax {
                item.frozenTaxParts = line.taxParts
            }
        }
    }

    /// Shown under the number: another invoice already has it (DESIGN.md: a warning, never a block).
    var isDuplicateNumber: Bool {
        InvoiceNumbering.isDuplicate(number, among: otherNumbers)
    }

    /// The notes on the most recently created invoice, so a sign-off or payment line carries over.
    private static func latestNotes(in context: ModelContext) -> String {
        var latest = FetchDescriptor<Invoice>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])
        latest.fetchLimit = 1
        return (try? context.fetch(latest).first?.notes) ?? ""
    }

    private static func numbers(in context: ModelContext, except invoice: Invoice?) -> [String] {
        var all = FetchDescriptor<Invoice>()
        all.propertiesToFetch = [\.number]
        let invoices = (try? context.fetch(all)) ?? []
        return invoices.filter { $0 !== invoice }.map(\.number)
    }

    /// The Add Item sheet's ✓: replaces the line with the same id, or adds it at the end. `mode` is the Amounts are the
    /// sheet opened with: a switch tapped just before can land after that, and its total must stay too.
    func upsert(_ line: Line, pricedAs mode: AmountsAre? = nil) {
        var line = line
        if let mode, mode != amountsAre, let currency {
            line = line.converted(from: mode, to: amountsAre, currency: currency)
        }
        if let index = lines.firstIndex(where: { $0.id == line.id }) {
            lines[index] = line
        } else {
            lines.append(line)
        }
    }

    /// The item sheet's tax section title, named as QuickBooks names its tax column. Never "Tax rate", which would sit
    /// beside the item's rate (its price).
    var taxWord: String {
        CountryTax(countryCode: settings.countryCode).taxWord
    }

    /// The Add Item sheet's rates: those not archived, in the order they were added.
    var taxRates: [TaxRate] {
        TaxRate.live(in: context)
    }

    /// The rate a new item starts with (Settings › Tax's default), unless it was archived.
    var defaultTaxRate: TaxRate? {
        settings.liveDefaultRate
    }

    /// Edit Item's Delete item.
    func deleteLine(id: Line.ID) {
        lines.removeAll { $0.id == id }
    }

    func moveLines(fromOffsets source: IndexSet, toOffset destination: Int) {
        lines.move(fromOffsets: source, toOffset: destination)
    }

    func deleteLines(atOffsets offsets: IndexSet) {
        lines.remove(atOffsets: offsets)
    }

    /// The default template's label, or the one this invoice picked.
    var templateLabel: String {
        template?.name ?? defaultTemplateLabel
    }

    /// The menu's first choice: follow Settings' template, named.
    var defaultTemplateLabel: String {
        String(localized: "Default (\(InvoiceTemplate(id: settings.templateID).name))")
    }

    /// The free plan's counter, which every new invoice is recorded in. Tests give their own.
    @ObservationIgnored var counter = FreeInvoiceCounter.shared

    /// Live, so the Template menu follows a purchase or refund. Tests fix it.
    @ObservationIgnored var premiumOverride: Bool?

    private var isPremium: Bool {
        premiumOverride ?? Plan.isPremium
    }

    /// "★ Premium" beside a template in the menu: on the free plan only.
    func showsPremiumBadge(on template: InvoiceTemplate) -> Bool {
        !isPremium && template.isPremium
    }

    /// The Template menu: nil goes back to the default. On the free plan a Premium template only explains itself.
    func pick(_ choice: InvoiceTemplate?) {
        if let choice, showsPremiumBadge(on: choice) {
            premiumTemplateNote = String(localized: "\(choice.name) is a Premium template.")
            return
        }
        template = choice
        premiumTemplateNote = nil
    }

    /// Everything the editor can change, to tell whether ✓ changed anything.
    private struct Snapshot: Equatable {
        let client: PersistentIdentifier?
        let number: String
        let issueDate: Date
        let dueDate: Date
        let amountsAre: AmountsAre
        let notes: String
        let template: InvoiceTemplate?
        let lines: [Line]
    }

    private var snapshot: Snapshot {
        Snapshot(
            client: client?.persistentModelID,
            number: number,
            issueDate: issueDate,
            dueDate: dueDate,
            amountsAre: amountsAre,
            notes: notes,
            template: template,
            lines: lines,
        )
    }
}
