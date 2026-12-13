import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Setup's Tax step (boards OnboardTax, OnboardTaxFilled, OnboardTaxCA, OnboardTaxUnreg, OnboardTaxError): "I'm
/// not registered", whether prices usually include tax, and the user's own rates. The app never suggests a rate;
/// the first row's name is pre-filled with the country's tax and its % starts empty.
@Observable
@MainActor
final class TaxStepModel {
    /// One rate row. Rows keep an identity so a field's error stays with its row when rows are removed.
    struct Row: Identifiable {
        let id = UUID()
        var input: TaxRateInput
    }

    /// The messages under one rate's fields; nil means nothing shown.
    struct RowErrors: Equatable {
        var name: String?
        var percent: String?
        var secondName: String?
        var secondPercent: String?
    }

    var notRegistered = false
    var amountsAre = AmountsAre.exclusive
    var rows: [Row]

    let tax: CountryTax
    private var feedback: [Row.ID: FieldFeedback<RowErrors>] = [:]
    private let locale: Locale
    private let profile: BusinessProfile
    private let context: ModelContext

    init(context: ModelContext, profile: BusinessProfile, locale: Locale) {
        self.context = context
        self.profile = profile
        self.locale = locale
        tax = CountryTax(countryCode: profile.countryCode)
        rows = [Row(input: TaxRateInput(name: tax.suggestedRateName, percent: ""))]
    }

    /// "Add another rate": a blank row, filled in by the user (never a preset).
    func addRate() {
        rows.append(Row(input: TaxRateInput(name: "", percent: "")))
    }

    /// Extra rates have a remove button; the first rate is the default and stays.
    func canRemove(_ row: Row) -> Bool {
        row.id != rows.first?.id
    }

    func remove(_ row: Row) {
        guard canRemove(row) else { return }
        rows.removeAll { $0.id == row.id }
    }

    /// "+ Add a second part (e.g. PST/SGST)", only where the country offers it (Canada, India). Its name starts
    /// as the country's usual second tax; its % starts empty.
    func addSecondPart(to row: Row) {
        guard let name = tax.suggestedSecondPartName, let index = index(of: row) else { return }
        rows[index].input.secondPart = TaxRateInput.Part(name: name, percent: "")
    }

    func removeSecondPart(from row: Row) {
        guard let index = index(of: row) else { return }
        rows[index].input.secondPart = nil
    }

    /// The line under a complete two-part rate: "Charged together as GST + PST" and, on the right, "12%".
    struct Combined: Equatable {
        let label: String
        let percent: String
    }

    func combined(for row: Row) -> Combined? {
        guard
            row.input.secondPart != nil, let parts = row.input.validated(locale: locale).parts,
            parts.components.count == 2
        else { return nil }
        return Combined(
            label: "Charged together as \(parts.displayName)",
            percent: TaxRateParts.percentText(parts.combinedPercent),
        )
    }

    /// The errors to show under `row`: none while it is being typed, its problems once the user leaves it, and
    /// cleared as soon as it is fixed (DESIGN.md, Saving and validation).
    func errors(for row: Row) -> RowErrors {
        feedback[row.id]?.shown ?? RowErrors()
    }

    func edited(_ row: Row) {
        feedback[row.id, default: FieldFeedback()].edited(problem: problems(of: row))
    }

    func left(_ row: Row) {
        feedback[row.id, default: FieldFeedback()].left(problem: problems(of: row))
    }

    /// The row's current problems, or nil when it has none to show (empty fields are never errors).
    private func problems(of row: Row) -> RowErrors? {
        let check = row.input.validated(locale: locale)
        let errors = RowErrors(
            name: check.nameMissing ? tax.rateNameMissingMessage : nil,
            percent: check.percentProblem?.message,
            secondName: check.secondPart?
                .nameMissing == true ? "Give this part a name, like \(tax.suggestedSecondPartName ?? "PST")." : nil,
            secondPercent: check.secondPart?.percentProblem?.message,
        )
        return errors == RowErrors() ? nil : errors
    }

    private func index(of row: Row) -> Int? {
        rows.firstIndex { $0.id == row.id }
    }

    /// Finish setup: saves the tax choice and marks setup finished, so the app opens to its tabs from now on.
    /// Does nothing while the line under the button says something is missing.
    func finish(now: Date = .now) throws {
        guard let result = validation.result else { return }
        try TaxSetup.apply(result, to: profile, in: context)
        profile.setupFinishedAt = now
        try context.save()
    }

    /// "Your rate" or "Your rates".
    var ratesHeading: String {
        CountryTax.ratesHeading(count: rows.count)
    }

    /// The grey line above Finish setup, or nil when it can be pressed. "Fix the rate above" waits until an
    /// error is showing under a rate (after leaving it); while the rate is still being typed it says "Finish".
    var missing: String? {
        guard let missing = validation.missing else { return nil }
        if missing == .fixRate, !feedback.values.contains(where: { $0.shown != nil }) {
            return String(localized: "Finish the rate above to continue.")
        }
        return missing.message(for: tax)
    }

    private var validation: TaxSetupInput.Validation {
        var input = TaxSetupInput(rates: rows.map(\.input))
        input.notRegistered = notRegistered
        input.amountsAre = amountsAre
        return input.validated(locale: locale)
    }
}
