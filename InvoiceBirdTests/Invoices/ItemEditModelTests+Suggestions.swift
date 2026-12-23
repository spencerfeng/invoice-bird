import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Saved items in the Add Item sheet: chips while there's no name, suggestions as one is typed.
@MainActor
struct ItemSuggestionsTests {
    private func sheet(
        _ store: ModelContainer,
        line: InvoiceEditorModel.Line? = nil,
        rates: [TaxRate] = [],
        mode: AmountsAre = .exclusive,
    ) throws -> ItemEditModel {
        try ItemEditModel(
            line: line,
            rates: rates,
            defaultRate: rates.first,
            savedItems: SavedItem.all(in: store.mainContext),
            amountsAre: mode,
            currency: #require(Currency(code: "AUD")),
            locale: Locale(identifier: "en_AU"),
        )
    }

    @Test func `with no name the three used last are chips; typing swaps them for matches`() throws {
        let store = try emptyStore()
        for (index, name) in ["Web copy", "Logo", "Web hosting", "Poster"].enumerated() {
            savedItem(name, 100, on: day(2026, 12, 1 + index), in: store)
        }
        let sheet = try sheet(store)
        #expect(sheet.recentItems.map(\.name) == ["Poster", "Web hosting", "Logo"])
        #expect(sheet.suggestions.isEmpty)

        sheet.name = "web"
        #expect(sheet.recentItems.isEmpty)
        #expect(sheet.suggestions.map(\.title) == ["Web hosting", "Web copy"], "the latest used first")

        sheet.name = "webinar"
        #expect(sheet.suggestions.isEmpty)
    }

    @Test func `at most six matches are listed`() throws {
        let store = try emptyStore()
        for index in 1 ... 8 {
            savedItem("Web \(index)", 100, on: day(2026, 12, index), in: store)
        }
        let sheet = try sheet(store)
        sheet.name = "web"
        #expect(sheet.suggestions.map(\.title) == ["Web 8", "Web 7", "Web 6", "Web 5", "Web 4", "Web 3"])
    }

    @Test func `the spoken label has the description the row leaves out`() throws {
        let store = try emptyStore()
        savedItem("Web hosting", description: "One year", 240, in: store)
        savedItem(description: "Website design", 150, in: store)
        let sheet = try sheet(store)
        sheet.name = "web"
        #expect(Set(sheet.suggestions.map(\.spokenLabel)) == [
            "Web hosting, One year, $240.00",
            "Website design, $150.00",
        ])
    }

    @Test func `picking one fills the sheet and hides the suggestions until the name is edited`() throws {
        let store = try emptyStore()
        savedItem("Web hosting", description: "One year", 240, in: store)
        savedItem("Web copy", 90, in: store)
        let sheet = try sheet(store)
        sheet.name = "web h"
        sheet.quantity = "3"

        try sheet.use(#require(sheet.suggestions.first).item)

        #expect(sheet.name == "Web hosting")
        #expect(sheet.description == "One year")
        #expect(sheet.unitPrice == "240")
        #expect(sheet.quantity == "1")
        #expect(sheet.suggestions.isEmpty)
        sheet.name = "Web"
        #expect(sheet.suggestions.count == 2)
    }

    @Test func `one without a name is found by its description and leaves the name empty`() throws {
        let store = try emptyStore()
        savedItem(description: "Website design", 150, in: store)
        let sheet = try sheet(store)
        sheet.name = "website"
        try sheet.use(#require(sheet.suggestions.first).item)
        #expect(sheet.name.isEmpty)
        #expect(sheet.description == "Website design")
    }

    @Test(arguments: [
        (AmountsAre.exclusive, "$100.00"), (.inclusive, "$110.00"), (.noTax, "$100.00"),
    ])
    func `a suggestion shows the price this invoice gets, the one picking it fills in`(
        mode: AmountsAre,
        price: String,
    ) throws {
        let store = try emptyStore()
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        savedItem("Hosting", 110, .inclusive, rate: gst, in: store)
        let sheet = try sheet(store, rates: [gst], mode: mode)
        sheet.name = "host"
        let suggestion = try #require(sheet.suggestions.first)
        #expect(suggestion.price == price)
        sheet.use(suggestion.item)
        #expect(sheet.makeLine().map { "$\($0.unitPrice).00" } == price)
    }

    @Test func `an archived rate's suggestion is priced with the sheet's own rate`() throws {
        let store = try emptyStore()
        let old = TaxRate(name: "Old GST", percent: 12)
        let gst = TaxRate(name: "GST", percent: 10)
        [old, gst].forEach(store.mainContext.insert)
        savedItem("Hosting", 112, .inclusive, rate: old, in: store)
        old.isArchived = true
        let sheet = try sheet(store, rates: [gst], mode: .inclusive)
        sheet.name = "host"
        #expect(sheet.suggestions.map(\.price) == ["$110.00"])
    }

    @Test func `editing a line offers nothing, and one deleted meanwhile is left out`() throws {
        let store = try emptyStore()
        let hosting = savedItem("Hosting", 240, in: store)
        try store.mainContext.save()
        let line = InvoiceEditorModel.Line(description: "Hosting", quantity: 1, unitPrice: 1, taxRate: nil)
        let edit = try sheet(store, line: line)
        #expect(edit.recentItems.isEmpty)
        edit.name = "host"
        #expect(edit.suggestions.isEmpty)

        let new = try sheet(store)
        store.mainContext.delete(hosting)
        try store.mainContext.save()
        #expect(new.recentItems.isEmpty)
        new.name = "host"
        #expect(new.suggestions.isEmpty)
        new.use(hosting)
        #expect(new.name == "host")
    }
}
