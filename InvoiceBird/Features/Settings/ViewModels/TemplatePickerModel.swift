import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The template screen (boards TemplatePicker, TemplatePickerPremium): six templates, a large preview and the accent
/// colour. Free prints Classic: other templates preview but can't be chosen. Any colour on either plan (decided with
/// Spencer, 2026-12-19), saved at once.
@Observable
@MainActor
final class TemplatePickerModel {
    struct Option: Identifiable {
        let template: InvoiceTemplate
        let showsPremiumBadge: Bool

        var name: String {
            template.name
        }

        var id: InvoiceTemplate {
            template
        }
    }

    /// The template the large preview shows: the chosen one, or a Premium one being looked at.
    private(set) var previewing: InvoiceTemplate
    /// A custom colour not yet saved: saved once the picker settles, not on every drag step. Nil when nothing new is
    /// picked.
    private(set) var pendingCustomHex: String?

    let settings: BusinessProfile
    /// Live: a purchase made from this screen's See Premium unlocks it at once. Tests fix it.
    var isPremium: Bool {
        premiumOverride ?? Plan.isPremium
    }

    /// Fixed by tests; nil follows ``Plan/isPremium``.
    @ObservationIgnored var premiumOverride: Bool?
    private let context: ModelContext
    private let locale: Locale
    private let calendar: Calendar

    init(
        settings: BusinessProfile,
        context: ModelContext,
        isPremium: Bool? = nil,
        locale: Locale = .current,
        calendar: Calendar = .current,
    ) {
        self.settings = settings
        self.context = context
        premiumOverride = isPremium
        self.locale = locale
        self.calendar = calendar
        previewing = settings.printedLook(isPremium: isPremium ?? Plan.isPremium).template
    }

    var showsPremiumBanner: Bool {
        !isPremium
    }

    var options: [Option] {
        InvoiceTemplate.allCases.map { Option(template: $0, showsPremiumBadge: !isPremium && $0.isPremium) }
    }

    /// What new invoices print: Classic on the free plan, the saved choice on Premium.
    var chosen: InvoiceTemplate {
        settings.printedLook(isPremium: isPremium).template
    }

    /// The saved colour, on either plan.
    var selectedAccent: AccentColor {
        settings.printedLook(isPremium: isPremium).accent
    }

    /// The saved colour is a custom one, not a preset: the rainbow circle shows as selected.
    var selectsCustom: Bool {
        selectedAccent.name == nil
    }

    /// Under the preview while a free user looks at a Premium template.
    var previewNote: String? {
        guard !isPremium, previewing.isPremium else { return nil }
        return String(localized: "\(previewing.name) is a Premium template. Your invoices use \(chosen.name).")
    }

    // MARK: Preview

    /// The large preview: a sample invoice to Northwind Studio in the template being viewed and the saved colour. Nil
    /// if it can't be made.
    var previewDocument: InvoiceDocument? {
        let look = InvoiceLook(
            template: previewing,
            accentColor: settings.printedLook(isPremium: isPremium).accentColor,
        )
        return try? InvoiceDocument(invoice: sample, settings: settings, calendar: calendar, locale: locale, look: look)
    }

    /// Made per preview so it follows the business; never saved. Its first line uses the business's default rate, if
    /// any, so the preview never suggests a rate.
    private var sample: Invoice {
        let today = calendar.startOfDay(for: .now)
        let due = calendar.date(byAdding: .day, value: settings.defaultTermsDays, to: today) ?? today
        let number = NumberFormatModel.preview(
            prefix: settings.numberPrefix,
            nextNumber: settings.nextInvoiceNumber,
            in: context,
        )
        let invoice = Invoice(number: number, currencyCode: settings.currencyCode, issueDate: today, dueDate: due)
        // A copy of the rate, not the rate itself: linking a saved rate would pull the sample into the store.
        let rate = settings.notRegistered ? nil : settings.defaultTaxRate.map { TaxRate($0.parts) }
        invoice.amountsAre = rate == nil ? .noTax : settings.defaultAmountsAre
        invoice.client = Client(name: String(localized: "Northwind Studio"))
        invoice.addLine(LineItem(
            name: String(localized: "Brand identity design"),
            itemDescription: String(localized: "Logo, palette and type guide"),
            quantity: 1,
            unitPrice: 1800,
            taxRate: rate,
        ))
        invoice.addLine(LineItem(
            itemDescription: String(localized: "Website design, per page"),
            quantity: 4,
            unitPrice: 150,
            taxRate: nil,
        ))
        invoice.notes = String(localized: "Thanks for your business.")
        return invoice
    }

    // MARK: Taps

    /// Previews the template; on Premium chooses it too (free already uses Classic).
    func tap(_ template: InvoiceTemplate) throws {
        previewing = template
        guard isPremium else { return }
        settings.templateID = template.id
        try context.saveOrRollback()
    }

    /// Premium just arrived from this screen: the previewed template is the one wanted, so choose it.
    func premiumArrived() throws {
        guard isPremium, previewing != chosen else { return }
        try tap(previewing)
    }

    /// A preset swatch, on either plan (Ink stored as none). It wins over a custom colour still being picked.
    func tap(_ accent: AccentColor) throws {
        pendingCustomHex = nil
        settings.accentColor = accent == .ink ? nil : accent.hex
        try context.saveOrRollback()
    }

    /// The custom picker moved to `hex`; ``customPickerSettled()`` saves it. Its own current colour isn't new.
    func pickCustom(hex: String) {
        pendingCustomHex = hex == selectedAccent.hex ? nil : hex
    }

    /// Saves the picked colour once the picker settles, if still new. Nothing picked saves nothing, so a restarted
    /// circle (folding the Duo rearranges the screen) never restores an older colour.
    func customPickerSettled() throws {
        guard let hex = pendingCustomHex else { return }
        pendingCustomHex = nil
        guard hex != selectedAccent.hex else { return }
        try chooseCustom(hex: hex)
    }

    /// The rainbow circle's colour picker, on either plan.
    func chooseCustom(hex: String) throws {
        // An unreadable colour changes nothing, rather than falling back to Ink.
        guard let colour = AccentColor(hex: hex) else { return }
        settings.accentColor = colour.hex
        try context.saveOrRollback()
    }
}
