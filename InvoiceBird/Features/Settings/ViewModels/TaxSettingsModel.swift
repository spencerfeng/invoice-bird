import Foundation
import InvoiceKit
import Observation
import SwiftData

/// The tax settings (board TaxSettings): country (changed in Your Business), not registered, new-invoice defaults, and
/// live and archived rates. Changes save at once and affect new invoices only.
@Observable
@MainActor
final class TaxSettingsModel {
    /// Exclusive or inclusive.
    struct AmountsChoice: Hashable, Identifiable {
        let amountsAre: AmountsAre
        let title: String

        var id: AmountsAre {
            amountsAre
        }
    }

    let settings: BusinessProfile
    let context: ModelContext

    init(settings: BusinessProfile, context: ModelContext) {
        self.settings = settings
        self.context = context
    }

    private var countryTax: CountryTax {
        CountryTax(countryCode: settings.countryCode)
    }

    /// The country with its flag, or a prompt when there's none.
    var country: String {
        let code = settings.countryCode
        guard let name = Locale(identifier: "en").localizedString(forRegionCode: code), !code.isEmpty else {
            return String(localized: "Choose country")
        }
        return CountryFlag.label(code: code, name: name)
    }

    var notRegisteredLabel: String {
        countryTax.notRegisteredLabel
    }

    /// Replaces the defaults while not registered; nil when registered (decided with Spencer, 2026-12-24).
    var notRegisteredNote: String? {
        guard settings.notRegistered else { return nil }
        return String(localized: "New invoices start with No tax. You can still change this on any invoice.")
    }

    var amountsChoices: [AmountsChoice] {
        [
            AmountsChoice(amountsAre: .exclusive, title: String(localized: "Exclusive of tax")),
            AmountsChoice(amountsAre: .inclusive, title: String(localized: "Inclusive of tax")),
        ]
    }

    var amountsAre: AmountsChoice {
        let current = settings.defaultAmountsAre == .inclusive ? AmountsAre.inclusive : .exclusive
        return amountsChoices.first { $0.amountsAre == current } ?? amountsChoices[0]
    }

    /// The default rate's name, or a prompt once it's gone.
    var defaultRateTitle: String {
        settings.defaultRateTitle
    }

    /// Live rates, oldest first, for the default menu and the list. The screen passes its query's rates to `live(_:)`
    /// and `archived(_:)`, so it follows changes made anywhere.
    var rates: [TaxRate] {
        Self.live(allRates)
    }

    var archived: [TaxRate] {
        Self.archived(allRates)
    }

    static func live(_ rates: [TaxRate]) -> [TaxRate] {
        rates.filter { !$0.isArchived }
    }

    static func archived(_ rates: [TaxRate]) -> [TaxRate] {
        rates.filter(\.isArchived)
    }

    private var allRates: [TaxRate] {
        (try? context.fetch(FetchDescriptor<TaxRate>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
    }

    // MARK: Changes

    func setNotRegistered(_ notRegistered: Bool) throws {
        settings.notRegistered = notRegistered
        try save()
    }

    func setAmountsAre(_ amountsAre: AmountsAre) throws {
        settings.defaultAmountsAre = amountsAre
        try save()
    }

    func setDefaultRate(_ rate: TaxRate) throws {
        settings.defaultTaxRate = rate
        try save()
    }

    /// Archive this rate (used on invoices) or Delete it (unused); either way it stops being the default.
    func remove(_ rate: TaxRate) throws {
        _ = try rate.remove(from: context)
    }

    func restore(_ rate: TaxRate) throws {
        rate.isArchived = false
        try save()
    }

    /// Saved at once; a failed save is undone, so the screen never shows a change that wasn't kept.
    private func save() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
