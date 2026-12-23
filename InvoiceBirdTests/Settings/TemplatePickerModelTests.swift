import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// The template screen (boards TemplatePicker, TemplatePickerPremium): templates, preview and accent colour, on free
/// and Premium.
@MainActor
struct TemplatePickerModelTests {
    private let australia = Locale(identifier: "en_AU")
    private func profile(in store: ModelContainer) -> BusinessProfile {
        let profile = BusinessProfile(name: "Feng Design Studio")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        store.mainContext.insert(profile)
        return profile
    }

    @Test func `on the free plan Classic is chosen, in Ink until a colour is picked, the other five marked Premium`(
    ) throws {
        let store = try emptyStore()
        let model = TemplatePickerModel(
            settings: profile(in: store),
            context: store.mainContext,
            isPremium: false,
            locale: australia,
            calendar: sydney,
        )

        #expect(model.showsPremiumBanner)
        #expect(model.options.map(\.name) == ["Classic", "Modern", "Minimal", "Bold", "Elegant", "Compact"])
        #expect(model.options.map(\.showsPremiumBadge) == [false, true, true, true, true, true])
        #expect(model.chosen == .classic)
        #expect(model.previewing == .classic)
        #expect(model.selectedAccent == .ink)
    }

    @Test func `on the free plan a Premium template can be previewed but not chosen`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: false,
            locale: australia,
            calendar: sydney,
        )

        try model.tap(.modern)
        #expect(model.previewing == .modern)
        #expect(model.chosen == .classic)
        #expect(settings.templateID == "classic")
        #expect(model.previewNote == "Modern is a Premium template. Your invoices use Classic.")

        try model.tap(.classic)
        #expect(model.previewNote == nil)
    }

    @Test func `on the free plan any colour can be chosen, custom too, saved at once for Classic`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: false,
            locale: australia,
            calendar: sydney,
        )
        let blue = try #require(AccentColor.presets.first { $0.name == "Blue" })

        try model.tap(blue)
        #expect(settings.accentColor == blue.hex)
        #expect(model.selectedAccent == blue)
        try model.chooseCustom(hex: "#FF6600")
        #expect(settings.accentColor == "#FF6600")
        #expect(model.selectsCustom)
        try model.tap(.ink)
        #expect(settings.accentColor == nil, "Ink is stored as none")
        #expect(model.chosen == .classic, "the templates are still Premium")
    }

    @Test func `on Premium every template and colour can be chosen, saved at once for new invoices`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: true,
            locale: australia,
            calendar: sydney,
        )
        #expect(model.showsPremiumBanner == false)
        #expect(model.options.allSatisfy { !$0.showsPremiumBadge })

        try model.tap(.bold)
        #expect(settings.templateID == "bold")
        #expect(model.chosen == .bold)
        #expect(model.previewNote == nil)

        let plum = try #require(AccentColor.presets.first { $0.name == "Plum" })
        try model.tap(plum)
        #expect(settings.accentColor == plum.hex)
        #expect(model.selectedAccent == plum)

        try model.chooseCustom(hex: "#ff6600")
        #expect(settings.accentColor == "#FF6600")
        try model.tap(.ink)
        #expect(settings.accentColor == nil)
        #expect(store.mainContext.hasChanges == false)

        let reopened = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: true,
            locale: australia,
            calendar: sydney,
        )
        #expect(reopened.previewing == .bold)
    }

    @Test func `buying Premium while previewing a Premium template chooses it`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: false,
            locale: australia,
            calendar: sydney,
        )
        try model.tap(.elegant)

        model.premiumOverride = true
        try model.premiumArrived()
        #expect(model.chosen == .elegant)
        #expect(settings.templateID == InvoiceTemplate.elegant.id)
    }

    @Test func `the preview is a sample invoice from your business in the previewed template`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        settings.accentColor = "#2457D6"
        let free = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: false,
            locale: australia,
            calendar: sydney,
        )
        try free.tap(.modern)

        let document = try #require(free.previewDocument)
        #expect(document.template == .modern)
        #expect(document.accent == AccentColor.stored("#2457D6"), "colours are free, so the preview is in yours")
        #expect(document.business.name == "Feng Design Studio")
        #expect(document.title == "TAX INVOICE")
        #expect(document.billTo.name == "Northwind Studio")
        #expect(document.lines.map(\.label.title) == ["Brand identity design", "Website design, per page"])
        #expect(document.lines.map(\.label.hasName) == [true, false], "shows an item with a name and one without")
        #expect(document.total == "$2,400.00", "no default rate, so no tax: the preview never suggests one")
        #expect(try store.mainContext.fetch(FetchDescriptor<Invoice>()).isEmpty, "the sample is never saved")

        let premium = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: true,
            locale: australia,
            calendar: sydney,
        )
        try premium.tap(.elegant)
        #expect(premium.previewDocument?.template == .elegant)
        #expect(premium.previewDocument?.accent == AccentColor.stored("#2457D6").printable)
    }

    @Test func `with a default rate the sample shows your own tax, and still is never saved`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        settings.defaultTaxRate = gst
        try store.mainContext.save()

        let model = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: false,
            locale: australia,
            calendar: sydney,
        )
        let document = try #require(model.previewDocument)
        #expect(document.taxRows.map(\.label) == ["GST 10% on $1,800.00"])
        #expect(document.total == "$2,580.00")
        try store.mainContext.save()
        #expect(try store.mainContext.fetch(FetchDescriptor<Invoice>()).isEmpty)
        #expect(try store.mainContext.fetch(FetchDescriptor<Client>()).isEmpty)
        #expect(try store.mainContext.fetch(FetchDescriptor<LineItem>()).isEmpty)
    }

    @Test func `a saved custom colour shows as the custom circle, and an unreadable one changes nothing`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: true,
            locale: australia,
            calendar: sydney,
        )
        #expect(model.selectsCustom == false)

        try model.chooseCustom(hex: "#FF6600")
        #expect(model.selectsCustom)
        try model.chooseCustom(hex: "not a colour")
        #expect(settings.accentColor == "#FF6600")
    }

    // MARK: The custom circle

    private func premiumModel(_ settings: BusinessProfile, in store: ModelContainer) -> TemplatePickerModel {
        TemplatePickerModel(
            settings: settings,
            context: store.mainContext,
            isPremium: true,
            locale: australia,
            calendar: sydney,
        )
    }

    @Test func `a colour picked in the custom circle is saved once the picker settles, not on every step`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = premiumModel(settings, in: store)

        model.pickCustom(hex: "#FF6600")
        #expect(settings.accentColor == nil, "nothing saved while the picker moves")
        try model.customPickerSettled()
        #expect(settings.accentColor == "#FF6600")
        #expect(model.selectsCustom)
    }

    @Test func `a preset tapped before the custom picker settles wins`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = premiumModel(settings, in: store)
        let blue = try #require(AccentColor.presets.first { $0.name == "Blue" })

        model.pickCustom(hex: "#FF6600")
        try model.tap(blue)
        try model.customPickerSettled()
        #expect(model.selectedAccent == blue)
    }

    @Test func `settling with nothing new picked saves nothing, so folding or unfolding can't undo a choice`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = premiumModel(settings, in: store)
        let blue = try #require(AccentColor.presets.first { $0.name == "Blue" })

        try model.tap(blue)
        // The circle following the choice, and starting again when the screen is rearranged.
        model.pickCustom(hex: blue.hex)
        try model.customPickerSettled()
        try model.customPickerSettled()
        #expect(model.selectedAccent == blue)
        #expect(model.selectsCustom == false)
    }

    @Test func `a colour synced in while the screen is open isn't overwritten by the custom circle`() throws {
        let store = try emptyStore()
        let settings = profile(in: store)
        let model = premiumModel(settings, in: store)

        settings.accentColor = "#123456"
        try model.customPickerSettled()
        #expect(settings.accentColor == "#123456")
    }
}
