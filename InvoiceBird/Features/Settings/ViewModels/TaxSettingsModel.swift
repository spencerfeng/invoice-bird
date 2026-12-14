import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Settings › Tax (board TaxSettings): the country (changed in Your business), Not registered, the defaults for
/// new invoices, the user's rates and the archived ones. Every change is saved at once and affects new invoices
/// only.
@Observable
@MainActor
final class TaxSettingsModel {
    /// One "Prices are" choice: "Plus GST" (exclusive) or "Including GST" (inclusive).
    struct PricesChoice: Hashable, Identifiable {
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

    /// "🇦🇺 Australia", or "Choose country" when there's none.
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

    var pricesChoices: [PricesChoice] {
        [
            PricesChoice(amountsAre: .exclusive, title: countryTax.pricesPlusLabel),
            PricesChoice(amountsAre: .inclusive, title: countryTax.pricesIncludingLabel),
        ]
    }

    var pricesAre: PricesChoice {
        let current = settings.defaultAmountsAre == .inclusive ? AmountsAre.inclusive : .exclusive
        return pricesChoices.first { $0.amountsAre == current } ?? pricesChoices[0]
    }

    /// "GST 10%", or "Choose a rate" once the default is gone.
    var defaultRateTitle: String {
        settings.defaultRateTitle
    }

    /// The live rates, oldest first: the default menu and Your tax rates. The screen passes its query's rates
    /// to `live(_:)` and `archived(_:)`, so it follows changes made anywhere.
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

    func setPricesAre(_ amountsAre: AmountsAre) throws {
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
