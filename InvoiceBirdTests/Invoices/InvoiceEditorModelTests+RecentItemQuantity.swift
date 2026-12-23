import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// A recent item whose tax changed: its price before tax is worked out from the old price for each quantity, so prices
/// under a cent aren't lost to rounding one unit.
extension InvoiceEditorModelTests {
    /// $0.14 including 12%, or another price, on an Inclusive invoice. Its rate is archived, so the item takes the
    /// sheet's.
    private func oldItem(
        _ price: String = "0.14",
        _ tax: TaxRateParts? = nil,
        in store: ModelContainer,
    ) throws -> InvoiceEditorModel.RecentItem {
        let archived = try rate(12, in: store)
        archived.isArchived = true
        return try .init(
            description: "Sticker",
            unitPrice: #require(Decimal(string: price)),
            amountsAre: .inclusive,
            taxParts: tax ?? archived.parts,
            taxRate: archived,
        )
    }

    private func rate(_ percent: Decimal, in store: ModelContainer) throws -> TaxRate {
        let rate = TaxRate(name: "GST", percent: percent)
        store.mainContext.insert(rate)
        try store.mainContext.save()
        return rate
    }

    private func sheet(
        _ line: InvoiceEditorModel.Line? = nil,
        rate: TaxRate?,
        in mode: AmountsAre,
        currency: String = "AUD",
    ) throws -> ItemEditModel {
        try ItemEditModel(
            line: line,
            rates: [rate].compactMap(\.self),
            defaultRate: rate,
            amountsAre: mode,
            currency: #require(Currency(code: currency)),
            locale: Locale(identifier: "en_AU"),
        )
    }

    @Test(arguments: [
        (AmountsAre.exclusive, "0.12", "0.125", "$137.50"),
        (.inclusive, "0.13", "0.1375", "$137.50"),
        (.noTax, "0.12", "0.125", "$125.00"),
    ])
    func `a price under a cent follows the quantity when the rate changed`(
        mode: AmountsAre,
        one: String,
        thousand: String,
        total: String,
    ) throws {
        let store = try emptyStore()
        let sheet = try sheet(rate: rate(10, in: store), in: mode)
        try sheet.use(oldItem(in: store))
        #expect(sheet.unitPrice == one)

        sheet.quantity = "1000"
        #expect(sheet.unitPrice == thousand)
        #expect(sheet.amounts?.total == total)

        sheet.quantity = "1"
        #expect(sheet.unitPrice == one)
    }

    @Test func `with no rate to take, the old tax still comes out for each quantity`() throws {
        let store = try emptyStore()
        let sheet = try sheet(rate: nil, in: .exclusive)
        try sheet.use(oldItem(in: store))
        sheet.quantity = "1000"
        #expect(sheet.unitPrice == "0.125")
        #expect(sheet.taxRate == nil)
        #expect(sheet.amounts?.total == "$125.00")
    }

    @Test(arguments: [("1", "90.91"), ("10", "90.909"), ("100", "90.9091"), ("2.5", "90.908")])
    func `an ordinary price takes decimals only when the quantity needs them`(quantity: String, price: String) throws {
        let store = try emptyStore()
        let sheet = try sheet(rate: rate(20, in: store), in: .exclusive)
        try sheet.use(oldItem("100", TaxRateParts(components: [TaxComponent(name: "GST", percent: 10)]), in: store))
        sheet.quantity = quantity
        #expect(sheet.unitPrice == price)
    }

    @Test func `both parts of an old rate come out, and yen starts from whole yen`() throws {
        let store = try emptyStore()
        let gst = try rate(20, in: store)
        let quebec = try TaxRateParts(components: [
            TaxComponent(name: "GST", percent: 5),
            TaxComponent(name: "QST", percent: #require(Decimal(string: "9.975"))),
        ])
        let canada = try sheet(rate: gst, in: .exclusive, currency: "CAD")
        try canada.use(oldItem("114.98", quebec, in: store))
        #expect(canada.unitPrice == "100")
        canada.quantity = "2.5"
        #expect(canada.unitPrice == "100.004")

        let japan = try sheet(rate: gst, in: .exclusive, currency: "JPY")
        try japan.use(oldItem("100", TaxRateParts(components: [TaxComponent(name: "Tax", percent: 10)]), in: store))
        #expect(japan.unitPrice == "91")
        japan.quantity = "10"
        #expect(japan.unitPrice == "90.9")
    }

    @Test(arguments: [AmountsAre.exclusive, .inclusive])
    func `the old price is remembered through a switch and later quantity edits, until it's saved`(
        opened: AmountsAre
    ) throws {
        let store = try emptyStore()
        let gst = try rate(10, in: store)
        let editor = newEditor(in: store)
        editor.client = client(in: store)
        editor.amountsAre = opened
        let added = try sheet(rate: gst, in: opened)
        try added.use(oldItem(in: store))
        try editor.upsert(#require(added.makeLine()), pricedAs: opened)

        for (mode, one, thousand) in [
            (AmountsAre.noTax, "0.12", "0.125"), (.inclusive, "0.13", "0.1375"), (.exclusive, "0.12", "0.125"),
        ] {
            editor.amountsAre = mode
            #expect(editor.lines[0].unitPrice == Decimal(string: one))
            for (quantity, price) in [("1000", thousand), ("1", one)] {
                let edit = try sheet(editor.lines[0], rate: gst, in: mode)
                edit.quantity = quantity
                try editor.upsert(#require(edit.makeLine()), pricedAs: mode)
                #expect(editor.lines[0].unitPrice == Decimal(string: price))
            }
        }

        let saved = try editor.save()
        let reopened = InvoiceEditorModel(
            context: store.mainContext, settings: editor.settings, invoice: saved, calendar: sydney,
        )
        let edit = try sheet(reopened.lines[0], rate: gst, in: .exclusive)
        edit.quantity = "1000"
        #expect(edit.unitPrice == "0.12", "the stored price is the typed one")
    }

    @Test func `a switch that lands late keeps the total the sheet showed`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        let added = try sheet(rate: rate(10, in: store), in: .exclusive)
        try added.use(oldItem(in: store))
        added.quantity = "1000"
        editor.amountsAre = .inclusive
        try editor.upsert(#require(added.makeLine()), pricedAs: .exclusive)
        #expect(editor.lines[0].unitPrice == Decimal(string: "0.1375"))
    }

    @Test func `a price typed or a tax picked by hand stays when the quantity changes`() throws {
        let store = try emptyStore()
        let gst = try rate(10, in: store)
        let typed = try sheet(rate: gst, in: .exclusive)
        try typed.use(oldItem(in: store))
        typed.unitPrice = "0.1"
        typed.unitPrice = "0.12"
        typed.quantity = "1000"
        #expect(typed.unitPrice == "0.12")

        let untaxed = try sheet(rate: gst, in: .exclusive)
        try untaxed.use(oldItem(in: store))
        untaxed.taxRate = nil
        untaxed.quantity = "1000"
        #expect(untaxed.unitPrice == "0.12")
    }

    @Test func `an unfinished quantity keeps the last good price, and the stepper matches typing`() throws {
        let store = try emptyStore()
        let sheet = try sheet(rate: rate(10, in: store), in: .exclusive)
        try sheet.use(oldItem(in: store))
        sheet.quantity = "1000"
        for unfinished in ["", "0", "1x", "-1", "1.2345"] {
            sheet.quantity = unfinished
            #expect(sheet.unitPrice == "0.125")
            #expect(sheet.priceError == nil)
        }
        sheet.quantity = "3"
        let typed = sheet.unitPrice
        sheet.quantity = "2"
        sheet.increase()
        #expect(sheet.unitPrice == typed)
    }

    @Test func `with the same Amounts are and tax, the price never moves with the quantity`() throws {
        let store = try emptyStore()
        let gst = try rate(10, in: store)
        let sheet = try sheet(rate: gst, in: .inclusive)
        try sheet.use(.init(
            description: "Sticker",
            unitPrice: #require(Decimal(string: "0.14")),
            amountsAre: .inclusive,
            taxParts: gst.parts,
            taxRate: gst,
        ))
        sheet.quantity = "1000"
        #expect(sheet.unitPrice == "0.14")
    }
}
