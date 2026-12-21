import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Settings (board Settings): the values on its rows, and the settings each row changes.
@Observable
@MainActor
final class SettingsModel {
    /// A menu choice and how it reads.
    struct Choice<Value: Hashable>: Hashable {
        let value: Value
        let title: String
    }

    let settings: BusinessProfile
    let context: ModelContext
    private let locale: Locale
    private let calendar: Calendar
    private let now: () -> Date
    /// Live, so the Premium card and the Template row follow a purchase, restore or refund. Tests fix it.
    var isPremium: Bool {
        premiumOverride ?? Plan.isPremium
    }

    private let premiumOverride: Bool?
    private let counter: FreeInvoiceCounter

    init(
        settings: BusinessProfile,
        context: ModelContext,
        locale: Locale = .current,
        calendar: Calendar = .current,
        isPremium: Bool? = nil,
        counter: FreeInvoiceCounter = .shared,
        now: @escaping () -> Date = { .now },
    ) {
        self.counter = counter
        self.settings = settings
        self.context = context
        self.locale = locale
        self.calendar = calendar
        self.now = now
        premiumOverride = isPremium
    }

    // MARK: Premium card (free plan)

    var freeInvoicesUsed: Int {
        counter.used(in: context, today: now())
    }

    /// "1 of 2", never past the limit.
    var freeInvoicesLine: String {
        let limit = FreeInvoiceCount.invoicesPerMonth
        return String(localized: "\(min(freeInvoicesUsed, limit)) of \(limit)")
    }

    var freeInvoicesProgress: Double {
        min(1, Double(freeInvoicesUsed) / Double(FreeInvoiceCount.invoicesPerMonth))
    }

    // MARK: Invoices

    /// The number the next new invoice gets, e.g. "INV-0042".
    var numberFormat: String {
        NumberFormatModel.preview(prefix: settings.numberPrefix, nextNumber: settings.nextInvoiceNumber, in: context)
    }

    /// "AUD $": the code, then the symbol where it differs.
    var currency: String {
        let code = settings.currencyCode
        let symbol = Self.symbol(for: code, locale: locale)
        return symbol == code ? code : "\(code) \(symbol)"
    }

    /// "Exclusive of tax"; "No tax" while not registered, since new invoices then have no tax.
    var amountsAre: String {
        settings.notRegistered ? Self.title(for: .noTax) : Self.title(for: settings.defaultAmountsAre)
    }

    /// Exclusive or inclusive; No tax comes from "I'm not registered", in Tax.
    var amountsChoices: [Choice<AmountsAre>] {
        [AmountsAre.exclusive, .inclusive].map { Choice(value: $0, title: Self.title(for: $0)) }
    }

    var canChangeAmountsAre: Bool {
        !settings.notRegistered
    }

    /// "GST 10%"; "Not registered" or "Choose a rate" when there's none to show.
    var tax: String {
        if settings.notRegistered {
            return String(localized: "Not registered")
        }
        return settings.defaultRateTitle
    }

    /// "Net 14", or "Due on receipt".
    var paymentTerms: String {
        Self.termsTitle(settings.defaultTermsDays)
    }

    static let paymentTermsChoices = [0, 7, 14, 30, 60]

    static func termsTitle(_ days: Int) -> String {
        days == 0 ? String(localized: "Due on receipt") : String(localized: "Net \(days)")
    }

    /// Every real currency by its code, the business's own first.
    var currencyChoices: [String] {
        Self.currencyChoices(yours: settings.currencyCode)
    }

    static func currencyChoices(yours: String) -> [String] {
        let all = Locale.Currency.isoCurrencies.compactMap { Currency(code: $0.identifier)?.code }
        return [yours] + Set(all).subtracting([yours]).sorted()
    }

    // MARK: Changes (each saved at once, for new invoices only)

    func setCurrency(_ code: String) throws {
        settings.currencyCode = code
        try context.save()
    }

    func setAmountsAre(_ amountsAre: AmountsAre) throws {
        settings.defaultAmountsAre = amountsAre
        try context.save()
    }

    func setPaymentTerms(_ days: Int) throws {
        settings.defaultTermsDays = days
        try context.save()
    }

    func setPaperSize(_ size: PaperSize) throws {
        settings.paperSize = size
        try context.save()
    }

    func setSendWith(_ method: SendMethod?) throws {
        settings.sendMethod = method
        try context.save()
    }

    // MARK: PDF and sending

    /// What new invoices print: Classic on the free plan, whatever is saved.
    var template: String {
        settings.printedLook(isPremium: isPremium).template.name
    }

    var paperSize: String {
        settings.paperSize.title
    }

    var sendWith: String {
        Self.sendWithTitle(settings.sendMethod)
    }

    /// Ask each time undoes the Send sheet's Remember my choice.
    var sendWithChoices: [(method: SendMethod?, title: String)] {
        [nil, SendMethod.appleMail, .otherApp].map { ($0, Self.sendWithTitle($0)) }
    }

    private static func sendWithTitle(_ method: SendMethod?) -> String {
        switch method {
        case .appleMail: String(localized: "Apple Mail")
        case .otherApp: String(localized: "Another email app")
        case nil: String(localized: "Ask each time")
        }
    }

    // MARK: Helpers

    static func title(for amountsAre: AmountsAre) -> String {
        switch amountsAre {
        case .exclusive: String(localized: "Exclusive of tax")
        case .inclusive: String(localized: "Inclusive of tax")
        case .noTax: String(localized: "No tax")
        }
    }

    /// "$" for AUD in Australia, "A$" elsewhere: the symbol as the user's region writes it.
    static func symbol(for code: String, locale: Locale) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.currencySymbol ?? code
    }

    /// The line at the bottom of Settings, as in Echo Fluent: "Version 1.2.3 (456)", from the app's Info.plist.
    nonisolated static func versionLine(info: [String: Any]?) -> String {
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return String(
            localized: "Version \(version) (\(build))",
            comment: "Settings' last line: the app's version and build number",
        )
    }
}
