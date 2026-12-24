import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct ItemEditModelTests {
    private let australia = Locale(identifier: "en_AU")
    private func aud() throws -> Currency {
        try #require(Currency(code: "AUD"))
    }

    private func rates(in store: ModelContainer) -> (gst: TaxRate, free: TaxRate) {
        let gst = TaxRate(name: "GST", percent: 10)
        let free = TaxRate(name: "GST free", percent: 0)
        store.mainContext.insert(gst)
        store.mainContext.insert(free)
        return (gst, free)
    }

    private func newItem(
        rates: [TaxRate],
        default rate: TaxRate?,
        amountsAre: AmountsAre = .exclusive,
    ) throws -> ItemEditModel {
        try ItemEditModel(
            line: nil,
            rates: rates,
            defaultRate: rate,
            amountsAre: amountsAre,
            currency: aud(),
            locale: australia,
        )
    }

    @Test func `a new item starts at quantity 1 with the default rate, and needs a description and a price`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let item = try newItem(rates: [gst, free], default: gst)

        #expect(item.isNew)
        #expect(item.quantity == "1")
        #expect(item.taxRate === gst)
        #expect(item.makeLine() == nil)

        item.description = "Revisions"
        #expect(item.makeLine() == nil)
        item.unitPrice = "95"
        let line = try #require(item.makeLine())
        #expect(line.description == "Revisions")
        #expect(line.quantity == 1)
        #expect(line.unitPrice == 95)
        #expect(line.taxRate === gst)
    }

    @Test func `editing a line shows its values and gives back the same line`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let existing = try InvoiceEditorModel.Line(
            description: "Website design, per page",
            quantity: #require(Decimal(string: "1.5")),
            unitPrice: 1800,
            taxRate: free,
        )
        let item = try ItemEditModel(
            line: existing,
            rates: [gst, free],
            defaultRate: gst,
            amountsAre: .exclusive,
            currency: aud(),
            locale: australia,
        )

        #expect(item.isNew == false)
        #expect(item.description == "Website design, per page")
        #expect(item.quantity == "1.5")
        #expect(item.unitPrice == "1800")
        #expect(item.taxRate === free)

        item.unitPrice = "2,000.50"
        let changed = try #require(item.makeLine())
        #expect(changed.id == existing.id)
        #expect(changed.unitPrice == Decimal(string: "2000.5"))
    }

    @Test(arguments: [("0.25", "$30.00"), (".5", "$60.00"), ("1.75", "$210.00")])
    func `a quantity can be part of an hour`(typed: String, total: String) throws {
        let item = try newItem(rates: [], default: nil)
        item.name = "Consulting"
        item.unitPrice = "120"
        item.quantity = typed
        item.leftQuantity()
        #expect(item.quantityError == nil)
        #expect(item.amounts?.total == total)
        #expect(item.makeLine()?.quantity == Decimal(string: typed))
    }

    @Test func `a quantity left empty goes back to 1`() throws {
        let item = try newItem(rates: [], default: nil)
        item.name = "Consulting"
        item.unitPrice = "120"
        item.quantity = ""
        #expect(item.makeLine() == nil)
        item.leftQuantity()
        #expect(item.quantity == "1")
        #expect(item.quantityError == nil)
        #expect(item.makeLine()?.quantity == 1)
    }

    @Test func `the amounts follow what's typed, like the board`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let item = try newItem(rates: [gst, free], default: gst)
        item.description = "Revisions"
        item.quantity = "3"
        #expect(item.amounts == nil)

        item.unitPrice = "95"
        let amounts = try #require(item.amounts)
        #expect(amounts.net == "$285.00")
        #expect(amounts.taxLabel == "GST 10%")
        #expect(amounts.tax == "$28.50")
        #expect(amounts.total == "$313.50")

        item.taxRate = free
        #expect(item.amounts?.taxLabel == "GST free")
        #expect(item.amounts?.total == "$285.00")
    }

    @Test func `with no tax on the invoice there's no rate to pick and no tax row`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let item = try newItem(rates: [gst, free], default: gst, amountsAre: .noTax)
        item.description = "Revisions"
        item.unitPrice = "95"
        #expect(item.showsTaxRates == false)
        #expect(item.amounts?.taxLabel == nil)
        #expect(item.amounts?.total == "$95.00")
    }

    @Test func `quantity and price errors show after leaving the field`() throws {
        let item = try newItem(rates: [], default: nil)
        item.unitPrice = "-5"
        item.priceEdited()
        #expect(item.priceError == nil)
        item.leftPrice()
        #expect(item.priceError == "Enter a rate of 0 or more.")

        item.quantity = "0"
        item.leftQuantity()
        #expect(item.quantityError == "Enter a quantity above 0.")

        item.quantity = "2"
        item.quantityEdited()
        #expect(item.quantityError == nil)
    }

    @Test func `a saved item fills the sheet, quantity back to one`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let item = try newItem(rates: [gst, free], default: gst)
        item.quantity = "4"
        item.use(savedItem(description: "Stock photography", 120, rate: free, in: store))

        #expect(item.description == "Stock photography")
        #expect(item.quantity == "1")
        #expect(item.unitPrice == "120")
        #expect(item.taxRate === free)
    }

    @Test func `numbers come back without thousands separators, so any iPhone can save them again`() throws {
        let india = Locale(identifier: "en_IN")
        let line = InvoiceEditorModel.Line(description: "Retainer", quantity: 1000, unitPrice: 150_000, taxRate: nil)
        let item = try ItemEditModel(
            line: line,
            rates: [],
            defaultRate: nil,
            amountsAre: .exclusive,
            currency: aud(),
            locale: india,
        )

        #expect(item.unitPrice == "150000")
        #expect(item.quantity == "1000")
        #expect(item.makeLine()?.unitPrice == 150_000)
    }

    @Test func `a line keeps an archived rate, listed and marked so it can be seen`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let old = TaxRate(name: "Old GST", percent: 12)
        old.isArchived = true
        store.mainContext.insert(old)
        let line = InvoiceEditorModel.Line(description: "Revisions", quantity: 1, unitPrice: 95, taxRate: old)

        let item = try ItemEditModel(
            line: line,
            rates: [gst, free],
            defaultRate: gst,
            amountsAre: .exclusive,
            currency: aud(),
            locale: australia,
        )

        #expect(item.rates.map(\.name) == ["GST", "GST free", "Old GST"])
        #expect(item.taxRate === old)
        #expect(old.choiceLabel == "Old GST 12% (archived)")
        #expect(free.choiceLabel == "GST free")
    }

    @Test func `no-tax invoices just say Amount, and the rate shows its currency`() throws {
        let item = try newItem(rates: [], default: nil, amountsAre: .noTax)
        #expect(item.netLabel == "Amount")
        #expect(item.currencySymbol == "$")
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        #expect(try newItem(rates: [gst, free], default: gst).netLabel == "Amount (excl. tax)")
    }
}

/// No tax on one item, and the rates changing under the open sheet (Spencer, 2026-12-23).
extension ItemEditModelTests {
    @Test func `an item with no tax says Amount, has no tax row and saves without a rate`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let item = try newItem(rates: [gst, free], default: gst)
        item.description = "Council permit fee"
        item.unitPrice = "120"

        item.taxRate = nil

        #expect(item.showsTaxRates)
        #expect(item.netLabel == "Amount")
        let amounts = try #require(item.amounts)
        #expect(amounts.net == "$120.00")
        #expect(amounts.taxLabel == nil)
        #expect(amounts.total == "$120.00")
        let line = try #require(item.makeLine())
        #expect(line.taxRate == nil)
    }

    @Test func `the tax card shows with no rates yet, and a new item without a default starts on No tax`() throws {
        let item = try newItem(rates: [], default: nil)
        #expect(item.showsTaxRates)
        #expect(item.taxRate == nil)
        #expect(try newItem(rates: [], default: nil, amountsAre: .inclusive).showsTaxRates)
        #expect(try newItem(rates: [], default: nil, amountsAre: .noTax).showsTaxRates == false)
    }

    @Test func `a saved item with no tax sets No tax; one whose rate is archived keeps the picked rate`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let old = TaxRate(name: "Old GST", percent: 12)
        old.isArchived = true
        store.mainContext.insert(old)
        let item = try newItem(rates: [gst, free], default: gst)

        item.use(savedItem("Revisions", 95, rate: old, in: store))
        #expect(item.taxRate === gst)

        item.use(savedItem("Council permit fee", 120, in: store))
        #expect(item.taxRate == nil)
    }

    @Test func `managing rates updates the list and keeps what was typed and picked`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let item = try newItem(rates: [gst, free], default: gst)
        item.description = "Revisions"
        item.quantity = "3"
        item.unitPrice = "95"
        let export = TaxRate(name: "Export", percent: 0)
        store.mainContext.insert(export)
        free.name = "No GST"

        item.refresh(rates: [gst, free, export])

        #expect(item.rates.map(\.name) == ["GST", "No GST", "Export"])
        #expect(item.taxRate === gst)
        #expect(item.description == "Revisions")
        #expect(item.quantity == "3")
        #expect(item.unitPrice == "95")
    }

    @Test func `a rate archived while the sheet is open leaves the list, unless it's the picked one`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let item = try newItem(rates: [gst, free], default: gst)

        free.isArchived = true
        item.refresh(rates: [gst])
        #expect(item.rates.map(\.name) == ["GST"])

        gst.isArchived = true
        item.refresh(rates: [])
        #expect(item.rates.map(\.name) == ["GST"])
        #expect(item.taxRate === gst)
        #expect(gst.choiceLabel == "GST 10% (archived)")
    }

    @Test func `a picked rate deleted while the sheet is open falls back to No tax`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        try store.mainContext.save()
        let item = try newItem(rates: [gst, free], default: gst)
        item.description = "Revisions"
        item.unitPrice = "95"

        #expect(try gst.remove(from: store.mainContext) == .deleted)

        // Before the refresh too: the sheet redraws behind the tax settings.
        #expect(item.taxRate == nil)
        #expect(item.rates.map(\.name) == ["GST free"])
        #expect(item.amounts?.taxLabel == nil)
        item.refresh(rates: [free])
        #expect(item.rates.map(\.name) == ["GST free"])
        #expect(item.netLabel == "Amount")
        let line = try #require(item.makeLine())
        #expect(line.taxRate == nil)
    }
}
