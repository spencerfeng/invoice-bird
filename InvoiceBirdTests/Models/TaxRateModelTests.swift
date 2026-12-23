import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct TaxRateModelTests {
    @Test func `an unused rate is deleted, a used one archived`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let unused = TaxRate(name: "VAT", percent: 20)
        let used = TaxRate(name: "GST", percent: 10)
        let invoice = sampleInvoice(in: store)
        context.insert(unused)
        context.insert(used)
        invoice.addLine(LineItem(itemDescription: "Design", quantity: 1, unitPrice: 100, taxRate: used))
        try context.save()

        #expect(try unused.remove(from: context) == .deleted)
        #expect(try used.remove(from: context) == .archived)
        try context.save()

        let remaining = try context.fetch(FetchDescriptor<TaxRate>())
        #expect(remaining.map(\.name) == ["GST"])
        #expect(remaining.first?.isArchived == true)
        #expect(invoice.sortedItems.first?.taxRate === used)
    }

    @Test func `a rate only a saved item uses is archived, so the item keeps its tax`() throws {
        let store = try emptyStore()
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        let item = savedItem("Hosting", 240, rate: gst, in: store)
        try store.mainContext.save()

        #expect(try gst.remove(from: store.mainContext) == .archived)
        #expect(item.taxRate === gst)

        store.mainContext.delete(item)
        try store.mainContext.save()
        #expect(try gst.remove(from: store.mainContext) == .deleted, "nothing uses it any more")
    }

    @Test func `the default rate is a link to one of the rates`() throws {
        let store = try diskStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(profile)
        store.mainContext.insert(gst)
        profile.defaultTaxRate = gst
        try store.mainContext.save()

        let fresh = ModelContext(store)
        let fetched = try #require(try fresh.fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(fetched.defaultTaxRate?.name == "GST")
    }

    @Test func `archiving the default rate clears the default`() throws {
        let store = try emptyStore()
        let context = store.mainContext
        let profile = BusinessProfile(name: "Incremental Digital")
        let gst = TaxRate(name: "GST", percent: 10)
        context.insert(profile)
        context.insert(gst)
        let invoice = sampleInvoice(in: store)
        invoice.addLine(LineItem(itemDescription: "Design", quantity: 1, unitPrice: 100, taxRate: gst))
        profile.defaultTaxRate = gst

        #expect(try gst.remove(from: context) == .archived)
        #expect(profile.defaultTaxRate == nil)
    }

    @Test func `a rate built from parts keeps the first two`() {
        let parts = TaxRateParts(components: [
            TaxComponent(name: "GST", percent: 5),
            TaxComponent(name: "PST", percent: 7),
            TaxComponent(name: "Extra", percent: 1),
        ])
        let rate = TaxRate(parts)
        #expect(rate.name == "GST")
        #expect(rate.secondPart == TaxComponent(name: "PST", percent: 7))
        #expect(rate.parts.components.count == 2)
    }
}
