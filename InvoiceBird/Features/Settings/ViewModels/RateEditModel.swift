import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The rate sheet (boards RateEdit, RateEditCA): a name and %, or a combined name with a % per part; a heading showing
/// tax on 100 as typed; archive (used) or delete (unused). The app never suggests a %; a second part only starts with
/// the country's usual name.
@Observable
@MainActor
final class RateEditModel {
    enum RateError: Error, Equatable {
        case incomplete
    }

    /// What the red button does: a rate used on invoices or saved items is archived so they stay correct; an
    /// unused one goes.
    enum Removal: Equatable {
        case archive, delete
    }

    /// The Name field: one name, or "GST + PST" for two parts.
    var name: String
    var percent: String
    private(set) var hasSecondPart: Bool
    var secondPercent: String

    private let rate: TaxRate?
    private let settings: BusinessProfile
    private let context: ModelContext
    private let locale: Locale

    init(rate: TaxRate?, settings: BusinessProfile, context: ModelContext, locale: Locale = .current) {
        self.rate = rate
        self.settings = settings
        self.context = context
        self.locale = locale
        name = rate?.parts.displayName ?? ""
        percent = rate.map { Self.text($0.percent, locale: locale) } ?? ""
        hasSecondPart = rate?.secondPart != nil
        secondPercent = rate?.secondPart.map { Self.text($0.percent, locale: locale) } ?? ""
    }

    var title: String {
        rate == nil ? String(localized: "New Rate") : String(localized: "Edit Rate")
    }

    private var countryTax: CountryTax {
        CountryTax(countryCode: settings.countryCode)
    }

    /// The Name field's example: the country's tax word, never a rate.
    var namePrompt: String {
        countryTax.suggestedRateName
    }

    // MARK: Parts

    /// The parts' names split from the Name field.
    private var partNames: [String] {
        guard hasSecondPart else { return [name.trimmingCharacters(in: .whitespaces)] }
        return name.split(separator: "+", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
    }

    /// The rate rows' titles: one generic title, or each part's name.
    var partTitles: [String] {
        guard hasSecondPart else { return [String(localized: "Rate")] }
        let names = partNames
        let first = names.first.flatMap(\.nilIfBlank) ?? String(localized: "First part")
        let second = names.count > 1 ? names[1]
            .nilIfBlank ?? String(localized: "Second part") : String(localized: "Second part")
        return [first, second]
    }

    /// Adds a second part: the name joins the country's usual second tax.
    func addSecondPart() {
        hasSecondPart = true
        let first = name.trimmingCharacters(in: .whitespaces).nilIfBlank ?? countryTax.suggestedRateName
        name = "\(first) + \(countryTax.suggestedSecondPartName ?? "")"
    }

    /// Back to the first part alone.
    func useSingleRate() {
        let first = partNames.first ?? ""
        hasSecondPart = false
        name = first
        secondPercent = ""
    }

    // MARK: Checks

    private var namesAreComplete: Bool {
        let names = partNames
        return names.count == (hasSecondPart ? 2 : 1) && names.allSatisfy { !$0.isEmpty }
    }

    private var validation: TaxRateInput.Validation {
        let names = partNames
        var input = TaxRateInput(name: names.first ?? "", percent: percent)
        if hasSecondPart {
            input.secondPart = TaxRateInput.Part(name: names.count > 1 ? names[1] : "", percent: secondPercent)
        }
        return input.validated(locale: locale)
    }

    var nameError: String? {
        if hasSecondPart {
            guard !namesAreComplete else { return nil }
            let example = "\(countryTax.suggestedRateName) + \(countryTax.suggestedSecondPartName ?? "PST")"
            return String(localized: "Name both parts, like \(example).")
        }
        return validation.nameMissing ? String(localized: "Give this rate a name, like \(namePrompt).") : nil
    }

    /// The first part's % problem, as setup words it.
    var percentError: String? {
        validation.percentProblem?.message
    }

    var secondPercentError: String? {
        validation.secondPart?.percentProblem?.message
    }

    var canSave: Bool {
        namesAreComplete && validation.parts != nil
    }

    // MARK: Heading

    /// The heading's name.
    var headingName: String {
        validation.parts?.displayName ?? name
    }

    /// "8.25%", or the parts added: "12%".
    var headingPercent: String {
        TaxRateParts.percentText(validation.parts?.combinedPercent ?? 0)
    }

    /// The tax on 100 in the business's currency, split by part for two parts.
    var headingExample: String? {
        guard let parts = validation.parts, let currency = Currency(code: settings.currencyCode) else { return nil }
        let hundred = Money(100, currency: currency).text(locale: locale)
        func tax(_ percent: Decimal) -> String {
            Money(percent, currency: currency).rounded().text(locale: locale)
        }
        guard parts.components.count > 1 else {
            return String(localized: "On \(hundred): \(tax(parts.combinedPercent)) tax")
        }
        let each = parts.components.map { "\($0.name) \(tax($0.percent))" }.joined(separator: " + ")
        return String(localized: "On \(hundred): \(each) tax")
    }

    // MARK: Usage and removal

    private var invoicesUsing: Int {
        Set((rate?.lineItems ?? []).compactMap { $0.invoice?.persistentModelID }).count
    }

    /// Nil for a new rate.
    var removal: Removal? {
        guard let rate else { return nil }
        return rate.isUsed ? .archive : .delete
    }

    var savedItemsUsing: Int {
        (rate?.savedItems ?? []).count
    }

    /// How many invoices and saved items use the rate, and that changing it won't affect sent invoices.
    var usage: String? {
        var lines: [String] = []
        let invoices = invoicesUsing
        if invoices > 0 {
            lines.append(String(
                localized: "Used on \(invoices) invoices. Changing the % won't affect invoices you've already sent."
            ))
        }
        let items = savedItemsUsing
        if items > 0 {
            lines.append(String(localized: "Used by \(items) saved items."))
        }
        return lines.isEmpty ? nil : lines.joined(separator: " ")
    }

    // MARK: Saving

    @discardableResult
    func save() throws -> TaxRate {
        guard canSave, let parts = validation.parts, let first = parts.components.first else {
            throw RateError.incomplete
        }
        let saved = rate ?? TaxRate(name: first.name, percent: first.percent)
        if rate == nil {
            context.insert(saved)
        }
        saved.name = first.name
        saved.percent = first.percent
        saved.secondPart = parts.components.dropFirst().first
        try context.save()
        return saved
    }

    /// "8.25" as the user's region writes it.
    private static func text(_ percent: Decimal, locale: Locale) -> String {
        percent.formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0 ... 3)))
    }
}
