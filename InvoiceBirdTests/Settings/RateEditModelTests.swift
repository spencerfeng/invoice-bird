import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// New rate and Edit rate (boards RateEdit, RateEditCA).
@MainActor
struct RateEditModelTests {
    private let us = Locale(identifier: "en_US")

    private func profile(
        in store: ModelContainer,
        country: String = "US",
        currency: String = "USD",
    ) -> BusinessProfile {
        let profile = BusinessProfile(name: "Feng Design Studio")
        profile.countryCode = country
        profile.currencyCode = currency
        store.mainContext.insert(profile)
        return profile
    }

    @Test func `a new rate starts empty, and the heading shows the tax on $100 as it's typed`() throws {
        let store = try emptyStore()
        let model = RateEditModel(rate: nil, settings: profile(in: store), context: store.mainContext, locale: us)

        #expect(model.title == "New Rate")
        #expect(model.name.isEmpty)
        #expect(model.percent.isEmpty)
        #expect(model.canSave == false)

        model.name = "Sales tax"
        model.percent = "8.25"
        #expect(model.headingName == "Sales tax")
        #expect(model.headingPercent == "8.25%")
        #expect(model.headingExample == "On $100.00: $8.25 tax")
        #expect(model.canSave)

        let rate = try model.save()
        #expect(rate.name == "Sales tax")
        #expect(rate.percent == Decimal(string: "8.25"))
        #expect(store.mainContext.hasChanges == false)
    }

    @Test func `what's typed is checked: a name, a rate from 0 to 100, up to 3 decimals`() throws {
        let store = try emptyStore()
        let model = RateEditModel(rate: nil, settings: profile(in: store), context: store.mainContext, locale: us)

        model.percent = "8.25"
        #expect(model.nameError == "Give this rate a name, like Sales tax.")
        model.name = "Sales tax"
        model.percent = "120"
        #expect(model.percentError == "Enter a rate from 0 to 100%.")
        model.percent = "8.8755"
        #expect(model.percentError == "Use up to 3 decimals.")
        #expect(model.canSave == false)
        #expect(throws: RateEditModel.RateError.incomplete) { try model.save() }
    }

    @Test func `a two-part rate is named "GST + PST", one row per part, and the heading shows each part's tax`() throws {
        let store = try emptyStore()
        let settings = profile(in: store, country: "CA", currency: "CAD")
        let canada = Locale(identifier: "en_CA")
        let model = RateEditModel(rate: nil, settings: settings, context: store.mainContext, locale: canada)
        #expect(model.namePrompt == "GST")
        model.name = "GST"
        model.percent = "5"
        model.addSecondPart()
        #expect(model.name == "GST + PST")
        #expect(model.partTitles == ["GST", "PST"])
        model.secondPercent = "7"

        #expect(model.headingName == "GST + PST")
        #expect(model.headingPercent == "12%")
        #expect(model.headingExample == "On $100.00: GST $5.00 + PST $7.00 tax")
        let rate = try model.save()
        #expect(rate.parts.summary == "GST + PST 12%")

        let edit = RateEditModel(rate: rate, settings: settings, context: store.mainContext, locale: canada)
        #expect(edit.name == "GST + PST")
        edit.name = "GST + QST"
        #expect(edit.partTitles == ["GST", "QST"])
        edit.name = "GST"
        #expect(edit.nameError == "Name both parts, like GST + PST.")
        #expect(edit.canSave == false)

        edit.useSingleRate()
        #expect(edit.name == "GST")
        #expect(edit.partTitles == ["Rate"])
        try edit.save()
        #expect(rate.secondPart == nil)
        #expect(rate.percent == 5)
    }

    @Test func `the name's prompt follows the country, never suggesting a rate`() throws {
        let store = try emptyStore()
        let us = RateEditModel(rate: nil, settings: profile(in: store), context: store.mainContext, locale: us)
        #expect(us.namePrompt == "Sales tax")
        #expect(us.percent.isEmpty)
    }

    @Test func `a used rate says where it's used and can only be archived; an unused one can be deleted`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let used = TaxRate(name: "Sales tax", percent: 8.25)
        let unused = TaxRate(name: "Old", percent: 5)
        [used, unused].forEach(store.mainContext.insert)
        settings.defaultTaxRate = used
        for number in 1 ... 2 {
            let invoice = Invoice(number: "INV-\(number)", currencyCode: "USD", issueDate: .now, dueDate: .now)
            store.mainContext.insert(invoice)
            invoice.addLine(LineItem(itemDescription: "Work", quantity: 1, unitPrice: 100, taxRate: used))
            invoice.addLine(LineItem(itemDescription: "More", quantity: 1, unitPrice: 100, taxRate: used))
        }

        let editUsed = RateEditModel(rate: used, settings: settings, context: store.mainContext, locale: us)
        #expect(editUsed.title == "Edit Rate")
        #expect(editUsed.percent == "8.25")
        #expect(editUsed.removal == .archive)
        #expect(editUsed.usage == "Used on 2 invoices. Changing the % won't affect invoices you've already sent.")
        let tax = TaxSettingsModel(settings: settings, context: store.mainContext)
        try tax.remove(used)
        #expect(used.isArchived)
        #expect(settings.defaultTaxRate == nil)

        let editUnused = RateEditModel(rate: unused, settings: settings, context: store.mainContext, locale: us)
        #expect(editUnused.removal == .delete)
        #expect(editUnused.usage == nil)
        try tax.remove(unused)
        #expect(try store.mainContext.fetch(FetchDescriptor<TaxRate>()).map(\.name) == ["Sales tax"])

        #expect(RateEditModel(rate: nil, settings: settings, context: store.mainContext, locale: us).removal == nil)
    }

    @Test func `a rate only saved items use says so and can only be archived`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let rate = TaxRate(name: "Sales tax", percent: 8)
        store.mainContext.insert(rate)
        savedItem("Hosting", 240, rate: rate, in: store)
        let model = RateEditModel(rate: rate, settings: settings, context: store.mainContext, locale: us)
        #expect(model.removal == .archive)
        #expect(model.usage == "Used by 1 saved item.")

        savedItem("Logo", 100, rate: rate, in: store)
        sampleInvoice(in: store).addLine(LineItem(itemDescription: "Work", quantity: 1, unitPrice: 1, taxRate: rate))
        #expect(model.usage == """
        Used on 1 invoice. Changing the % won't affect invoices you've already sent. Used by 2 saved items.
        """)
    }

    @Test func `each part's % is checked, and there's no example until the rate is complete`() throws {
        let store = try emptyStore()
        let settings = profile(in: store, country: "CA", currency: "CAD")
        let model = RateEditModel(
            rate: nil,
            settings: settings,
            context: store.mainContext,
            locale: Locale(identifier: "en_CA"),
        )
        model.name = "GST"
        model.percent = "abc"
        #expect(model.percentError == "Enter the rate as a number, without the % sign.")
        #expect(model.headingExample == nil)

        model.percent = "5"
        model.addSecondPart()
        model.secondPercent = "101"
        #expect(model.secondPercentError == "Enter a rate from 0 to 100%.")
        #expect(model.canSave == false)
    }
}
