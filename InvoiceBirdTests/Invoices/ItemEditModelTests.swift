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

    @Test func `the quantity buttons step by one and never go below one`() throws {
        let item = try newItem(rates: [], default: nil)
        item.increase()
        item.increase()
        #expect(item.quantity == "3")
        item.quantity = "2.5"
        item.decrease()
        #expect(item.quantity == "1.5")
        item.decrease()
        #expect(item.quantity == "1")
        #expect(item.canDecrease == false)
        item.quantity = "abc"
        item.increase()
        #expect(item.quantity == "1")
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

    @Test func `a recent item fills the sheet, quantity back to one`() throws {
        let store = try emptyStore()
        let (gst, free) = rates(in: store)
        let item = try newItem(rates: [gst, free], default: gst)
        item.quantity = "4"
        let recent = InvoiceEditorModel.Line(
            description: "Stock photography",
            quantity: 2,
            unitPrice: 120,
            taxRate: free,
        )

        item.use(recent)

        #expect(item.description == "Stock photography")
        #expect(item.quantity == "1")
        #expect(item.unitPrice == "120")
        #expect(item.taxRate === free)
        #expect(item.makeLine()?.id != recent.id)
    }

    @Test func `numbers come back without thousands separators, so any iPhone can save them again`() throws {
        let india = Locale(identifier: "en_IN")
        let line = InvoiceEditorModel.Line(description: "Retainer", quantity: 999, unitPrice: 150_000, taxRate: nil)
        let item = try ItemEditModel(
            line: line,
            rates: [],
            defaultRate: nil,
            amountsAre: .exclusive,
            currency: aud(),
            locale: india,
        )

        #expect(item.unitPrice == "150000")
        item.increase()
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
        #expect(item.label(for: old) == "Old GST 12% (archived)")
        #expect(item.label(for: free) == "GST free")
    }

    @Test func `no-tax invoices just say Amount, and the rate shows its currency`() throws {
        let item = try newItem(rates: [], default: nil, amountsAre: .noTax)
        #expect(item.netLabel == "Amount")
        #expect(item.currencySymbol == "$")
        #expect(try newItem(rates: [], default: nil).netLabel == "Amount (excl. tax)")
    }
}
