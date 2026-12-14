import Foundation
import InvoiceKit
import Observation
import SwiftData

/// New invoice and Edit invoice (board InvoiceEditor), a ✕ / ✓ sheet. Nothing is created or changed until ✓
/// saves without errors: a new invoice shows the next number but takes it, and counts on the free plan, only
/// then (BUILD_PLAN, Phase 7, decided 2026-12-13).
@Observable
@MainActor
final class InvoiceEditorModel {
    /// One line as edited here; it becomes a `LineItem` only on save.
    struct Line: Identifiable, Equatable {
        var id = UUID()
        var description: String
        var quantity: Decimal
        var unitPrice: Decimal
        var taxRate: TaxRate?

        init(id: UUID = UUID(), description: String, quantity: Decimal, unitPrice: Decimal, taxRate: TaxRate?) {
            self.id = id
            self.description = description
            self.quantity = quantity
            self.unitPrice = unitPrice
            self.taxRate = taxRate
        }

        /// A stored line, to edit or to start a new one from.
        init(item: LineItem) {
            self.init(
                description: item.itemDescription,
                quantity: item.quantity,
                unitPrice: item.unitPrice,
                taxRate: item.taxRate,
            )
        }

        /// Same values, and the very same rate.
        static func == (lhs: Line, rhs: Line) -> Bool {
            lhs.id == rhs.id && lhs.description == rhs.description && lhs.quantity == rhs.quantity
                && lhs.unitPrice == rhs.unitPrice && lhs.taxRate === rhs.taxRate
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
    var amountsAre: AmountsAre
    var notes = ""
    /// This invoice's own template; nil follows Settings ("Default (Classic)").
    private(set) var template: InvoiceTemplate?
    /// Shown after picking a Premium template on the free plan, which leaves the template as it was.
    private(set) var premiumTemplateNote: String?

    let isNew: Bool
    /// The draft being edited; nil for a new invoice until ✓ creates it.
    private let invoice: Invoice?
    private let context: ModelContext
    private let settings: BusinessProfile
    private let calendar: Calendar
    /// Every other invoice's number, for the duplicate warning.
    private let otherNumbers: [String]

    init(context: ModelContext, settings: BusinessProfile, today: Date, calendar: Calendar = .current) {
        self.context = context
        self.settings = settings
        self.calendar = calendar
        invoice = nil
        isNew = true
        otherNumbers = Self.numbers(in: context, except: nil)
        number = InvoiceNumbering(prefix: settings.numberPrefix, nextNumber: settings.nextInvoiceNumber)?
            .numberForNewInvoice(existing: otherNumbers) ?? ""
        issueDate = today
        dueDate = PaymentTerms.dueDate(issued: today, days: settings.defaultTermsDays, calendar: calendar)
        amountsAre = settings.notRegistered ? .noTax : settings.defaultAmountsAre
        notes = Self.latestNotes(in: context)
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

    /// Edits `invoice` (a draft): its details are copied here, and nothing changes on it until ✓.
    init(context: ModelContext, settings: BusinessProfile, invoice: Invoice, calendar: Calendar = .current) {
        self.context = context
        self.settings = settings
        self.calendar = calendar
        self.invoice = invoice
        isNew = false
        otherNumbers = Self.numbers(in: context, except: invoice)
        client = invoice.client
        number = invoice.number
        issueDate = invoice.issueDate
        dueDate = invoice.dueDate
        amountsAre = invoice.amountsAre
        notes = invoice.notes
        template = invoice.templateID.map(InvoiceTemplate.init(id:))
        lines = invoice.sortedItems.map(Line.init(item:))
    }

    /// "Net 14": the days from the issue date to the due date.
    var termsDays: Int {
        PaymentTerms.days(issued: issueDate, due: dueDate, calendar: calendar)
    }

    enum SaveError: Error, Equatable {
        /// ✓ was tapped while something is missing; the button is off then, so this is a programming error.
        case incomplete
    }

    /// ✓: creates the draft, or saves over the one being edited. Its number is taken now, so the stored next
    /// number moves past it.
    @discardableResult
    func save(now: Date = .now) throws -> Invoice {
        guard missing == nil else { throw SaveError.incomplete }
        let target = invoice ?? {
            let new = Invoice(number: "", currencyCode: settings.currencyCode, issueDate: issueDate, dueDate: dueDate)
            new.createdAt = now
            context.insert(new)
            return new
        }()
        target.updatedAt = now
        target.renumber(to: number.trimmingCharacters(in: .whitespaces), settings: settings)
        apply(to: target)
        try context.save()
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
                itemDescription: line.description,
                quantity: line.quantity,
                unitPrice: line.unitPrice,
                taxRate: line.taxRate,
            )
            invoice.addLine(item)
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

    /// The Add item sheet's ✓: replaces the line with the same id, or adds it at the end.
    func upsert(_ line: Line) {
        if let index = lines.firstIndex(where: { $0.id == line.id }) {
            lines[index] = line
        } else {
            lines.append(line)
        }
    }

    /// The item sheet's tax section title, as QuickBooks names its tax column: "GST", "VAT", "Sales tax" or "Tax".
    /// Never "Tax rate", which would sit next to the item's Rate (its price).
    var taxWord: String {
        CountryTax(countryCode: settings.countryCode).taxWord
    }

    /// The Add item sheet's rates: those not archived, in the order they were added.
    var taxRates: [TaxRate] {
        let all = FetchDescriptor<TaxRate>(
            predicate: #Predicate { !$0.isArchived },
            sortBy: [SortDescriptor(\.createdAt)],
        )
        return (try? context.fetch(all)) ?? []
    }

    /// The rate a new item starts with (Settings > Tax's default), unless it was archived.
    var defaultTaxRate: TaxRate? {
        settings.defaultTaxRate.flatMap { $0.isArchived ? nil : $0 }
    }

    /// The Add item sheet's chips: the latest line for each description on earlier invoices, newest first.
    func recentItems(limit: Int = 3) -> [Line] {
        // In each invoice's own line order, so lines from one invoice come out as they were arranged.
        let items = (try? context.fetch(FetchDescriptor<LineItem>(sortBy: [SortDescriptor(\.sortIndex)]))) ?? []
        // Not this invoice's own lines, and not a void invoice's: it was cancelled.
        let earlier = items.filter { item in
            guard let owner = item.invoice else { return false }
            return owner !== invoice && owner.voidedAt == nil
        }
        return RecentItems.pick(earlier, limit: limit, description: \.itemDescription) {
            $0.invoice?.updatedAt ?? .distantPast
        }
        .map(Line.init(item:))
    }

    /// Edit item's Delete item.
    func deleteLine(id: Line.ID) {
        lines.removeAll { $0.id == id }
    }

    func moveLines(fromOffsets source: IndexSet, toOffset destination: Int) {
        lines.move(fromOffsets: source, toOffset: destination)
    }

    func deleteLines(atOffsets offsets: IndexSet) {
        lines.remove(atOffsets: offsets)
    }

    /// "Default (Classic)", or the template this invoice picked.
    var templateLabel: String {
        template?.name ?? defaultTemplateLabel
    }

    /// The menu's first choice: follow Settings' template, named.
    var defaultTemplateLabel: String {
        String(localized: "Default (\(InvoiceTemplate(id: settings.templateID).name))")
    }

    /// The Template menu: nil goes back to the default. Premium templates need Premium, which comes in phase 12;
    /// until then everyone is on the free plan.
    func pick(_ choice: InvoiceTemplate?) {
        if let choice, choice.isPremium {
            premiumTemplateNote = String(localized: "\(choice.name) is a Premium template.")
            return
        }
        template = choice
        premiumTemplateNote = nil
    }

    /// A tax row in the Totals card: "GST 10%" and its amount.
    struct TaxRow: Equatable {
        let label: String
        let amount: String
    }

    /// The Totals card: Subtotal, a row per tax rate part, and Total due, as text.
    struct Summary: Equatable {
        let subtotal: String
        let taxRows: [TaxRow]
        let total: String
    }

    /// Nil only if the currency or the lines can't be totalled (an unknown currency code).
    func summary(locale: Locale = .current) -> Summary? {
        guard let totals else { return nil }
        return Summary(
            subtotal: totals.subtotal.text(locale: locale),
            taxRows: totals.taxLines.map { taxLine in
                let rate = "\(taxLine.name) \(TaxRateParts.percentText(taxLine.percent))"
                return TaxRow(
                    label: amountsAre == .inclusive ? String(localized: "Includes \(rate)") : rate,
                    amount: taxLine.amount.text(locale: locale),
                )
            },
            total: totals.total.text(locale: locale),
        )
    }

    /// The amount on the right of an item: quantity × unit price, as typed, rounded to the currency.
    func amountText(for line: Line, locale: Locale = .current) -> String {
        guard let currency else { return "" }
        return (Money(line.unitPrice, currency: currency) * line.quantity).rounded().text(locale: locale)
    }

    /// The line under an item's description: "1 × $1,800.00 · GST 10%", "4 × $150.00 · GST free", or without the
    /// rate when the invoice has no tax.
    func caption(for line: Line, locale: Locale = .current) -> String {
        let price = currency.map { Money(line.unitPrice, currency: $0).text(locale: locale) } ?? "\(line.unitPrice)"
        let amount = "\(line.quantity.formatted(.number.locale(locale))) × \(price)"
        guard amountsAre != .noTax, let parts = line.taxRate?.parts else { return amount }
        let rate = parts.lineLabel
        return "\(amount) · \(rate)"
    }

    /// The invoice's currency; nil only for a code no currency has (the editor can't price lines then).
    var currency: Currency? {
        Currency(code: invoice?.currencyCode ?? settings.currencyCode)
    }

    private var totals: InvoiceTotals? {
        guard let currency else { return nil }
        let inputs = lines.map {
            LineInput(
                quantity: $0.quantity,
                unitPrice: Money($0.unitPrice, currency: currency),
                taxRate: $0.taxRate?.parts,
            )
        }
        return try? InvoiceTotals(currency: currency, amountsAre: amountsAre, lines: inputs)
    }
}
