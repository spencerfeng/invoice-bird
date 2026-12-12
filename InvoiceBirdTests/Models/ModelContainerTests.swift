import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct ModelContainerTests {
    @Test func `the store saves and reads back a business profile`() throws {
        let container = try AppModelContainer.inMemory()
        let profile = BusinessProfile(name: "Incremental Digital")
        container.mainContext.insert(profile)
        try container.mainContext.save()

        let fetched = try container.mainContext.fetch(FetchDescriptor<BusinessProfile>())
        #expect(fetched.map(\.name) == ["Incremental Digital"])
    }

    @Test func `sync on and off use the same store file, differing only in iCloud`() {
        let off = AppModelContainer.configuration(sync: false)
        let on = AppModelContainer.configuration(sync: true)
        #expect(off.url == on.url)
        #expect(off.cloudKitContainerIdentifier == nil)
        #expect(on.cloudKitContainerIdentifier == "iCloud.com.spencerfeng.invoicebird")
    }

    @Test func `money and rates survive a save exactly`() throws {
        let store = try diskStore()
        let quebec = TaxRate(name: "GST", percent: dec("5"))
        quebec.secondPart = TaxComponent(name: "QST", percent: dec("9.975"))
        let line = LineItem(itemDescription: "Sponge", quantity: dec("3"), unitPrice: dec("0.1"), taxRate: quebec)
        line.frozenTaxParts = quebec.parts
        store.mainContext.insert(quebec)
        store.mainContext.insert(line)
        try store.mainContext.save()

        let fresh = ModelContext(store)
        let rate = try #require(try fresh.fetch(FetchDescriptor<TaxRate>()).first)
        let fetchedLine = try #require(try fresh.fetch(FetchDescriptor<LineItem>()).first)
        #expect(rate.secondPart?.percent == dec("9.975"))
        #expect(fetchedLine.unitPrice == dec("0.1"))
        #expect(fetchedLine.unitPrice * fetchedLine.quantity == dec("0.3"))
        #expect(fetchedLine.frozenTaxParts?.components.last?.percent == dec("9.975"))
    }

    @Test func `the business profile's settings survive a save`() throws {
        let store = try diskStore()
        let profile = BusinessProfile(name: "Incremental Digital")
        profile.address = PostalAddress(
            street: "1 George Street",
            city: "Sydney",
            state: "NSW",
            postcode: "2000",
            countryCode: "AU",
        )
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        profile.paperSize = .a4
        profile.defaultAmountsAre = .inclusive
        profile.sendMethod = .appleMail
        profile.logoOriginalData = Data([1, 2, 3])
        profile.logoCrop = LogoCrop(x: 0.1, y: 0.2, width: 0.5, height: 0.4)
        store.mainContext.insert(profile)
        try store.mainContext.save()

        let fetched = try #require(try ModelContext(store).fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(fetched.address?.city == "Sydney")
        #expect(fetched.paperSize == .a4)
        #expect(fetched.defaultAmountsAre == .inclusive)
        #expect(fetched.sendMethod == .appleMail)
        #expect(fetched.logoOriginalData == Data([1, 2, 3]))
        #expect(fetched.logoCrop == LogoCrop(x: 0.1, y: 0.2, width: 0.5, height: 0.4))
        #expect(fetched.defaultTermsDays == 14)
        #expect(fetched.logoRemovesBackground)
        #expect(fetched.logoAutoTrims)
    }
}
