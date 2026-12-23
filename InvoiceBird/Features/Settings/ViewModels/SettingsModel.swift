import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Settings (board Settings): the values on its rows, and the settings each row changes.
@Observable
@MainActor
final class SettingsModel {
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

    /// The next invoice's number.
    var numberFormat: String {
        NumberFormatModel.preview(prefix: settings.numberPrefix, nextNumber: settings.nextInvoiceNumber, in: context)
    }

    /// The currency code, then its symbol where it differs.
    var currency: String {
        let code = settings.currencyCode
        let symbol = Self.symbol(for: code, locale: locale)
        return symbol == code ? code : "\(code) \(symbol)"
    }

    /// The default rate, or the not-registered or choose-a-rate wording.
    var tax: String {
        if settings.notRegistered {
            return String(localized: "Not registered")
        }
        return settings.defaultRateTitle
    }

    /// The payment terms' name.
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

    /// "$" for AUD in Australia, "A$" elsewhere: the symbol as the user's region writes it.
    static func symbol(for code: String, locale: Locale) -> String {
        let formatter = NumberFormatter()
        formatter.locale = locale
        formatter.numberStyle = .currency
        formatter.currencyCode = code
        return formatter.currencySymbol ?? code
    }

    /// The version and build from the Info.plist, for the bottom of Settings.
    nonisolated static func versionLine(info: [String: Any]?) -> String {
        let version = info?["CFBundleShortVersionString"] as? String ?? "–"
        let build = info?["CFBundleVersion"] as? String ?? "–"
        return String(
            localized: "Version \(version) (\(build))",
            comment: "Settings' last line: the app's version and build number",
        )
    }
}
