import CoreData
import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// A store made by an earlier version of the app opens in this one with everything in it.
@MainActor
struct SchemaMigrationTests {
    private static let quebec = TaxRateParts(components: [
        TaxComponent(name: "GST", percent: 5),
        TaxComponent(name: "QST", percent: Decimal(string: "9.975") ?? 0),
    ])
    private static let address = PostalAddress(
        street: "12 Harbour Street", city: "Surry Hills", state: "NSW", postcode: "2010", countryCode: "AU",
    )

    private func temporaryStoreURL() throws -> URL {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appending(path: "Old.store")
    }

    /// Writes a store with the version 1 models only, no migration plan, then closes it.
    private func makeVersion1Store(at url: URL) throws {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let store = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none),
        )
        let context = store.mainContext

        let rate = SchemaV1.TaxRate(name: "GST", percent: 15)
        rate.secondPart = TaxComponent(name: "QST", percent: dec("9.975"))
        context.insert(rate)

        let business = SchemaV1.BusinessProfile(name: "Feng Design")
        business.address = Self.address
        business.currencyCode = "AUD"
        business.paperSize = .letter
        business.defaultAmountsAre = .inclusive
        business.sendMethod = .otherApp
        business.logoOriginalData = Data(repeating: 7, count: 300_000)
        business.logoCrop = LogoCrop(x: 0.1, y: 0.2, width: 0.5, height: 0.4)
        business.nextInvoiceNumber = "0044"
        business.setupFinishedAt = day(2026, 12, 1)
        context.insert(business)
        business.defaultTaxRate = rate

        let client = SchemaV1.Client(name: "Northwind Studio")
        client.email = "billing@northwind.example"
        client.address = Self.address
        context.insert(client)

        let draft = SchemaV1.Invoice(number: "INV-0043")
        draft.currencyCode = "AUD"
        context.insert(draft)
        draft.client = client
        addLine("Label illustration", quantity: "1", price: "680", to: draft, rate: rate)

        let sent = SchemaV1.Invoice(number: "INV-0042")
        sent.currencyCode = "AUD"
        sent.amountsAre = .inclusive
        sent.issueDate = day(2026, 12, 7)
        sent.dueDate = day(2026, 12, 21)
        sent.sentAt = day(2026, 12, 7)
        context.insert(sent)
        sent.client = client
        var snapshot = ClientSnapshot(of: Client(name: "Northwind as sent"))
        snapshot.address = Self.address
        sent.sentWith = SentDetails(templateID: "modern", accentColor: "#0F766E", client: snapshot)
        addLine("Brand identity design", quantity: "1", price: "1800", to: sent, rate: rate, frozen: Self.quebec)
        addLine("Words", quantity: "1000", price: "0.125", to: sent, rate: nil)
        try context.save()
    }

    private func addLine(
        _ description: String,
        quantity: String,
        price: String,
        to invoice: SchemaV1.Invoice,
        rate: SchemaV1.TaxRate?,
        frozen: TaxRateParts? = nil,
    ) {
        let line = SchemaV1.LineItem(itemDescription: description)
        line.quantity = dec(quantity)
        line.unitPrice = dec(price)
        line.sortIndex = invoice.items?.count ?? 0
        line.frozenTaxParts = frozen
        invoice.modelContext?.insert(line)
        line.invoice = invoice
        line.taxRate = rate
    }

    private func open(_ url: URL) throws -> ModelContainer {
        try ModelContainer(
            for: AppModelContainer.schema,
            migrationPlan: InvoiceBirdMigrationPlan.self,
            configurations: ModelConfiguration(schema: AppModelContainer.schema, url: url, cloudKitDatabase: .none),
        )
    }

    /// The hashes are from a store made by the app as it was before item names (commit 287a654). If one differs, the
    /// frozen models no longer describe the stores people have, and those stores won't open.
    @Test func `the frozen version 1 is the one installed copies have`() throws {
        let url = try temporaryStoreURL()
        try makeVersion1Store(at: url)
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: url)
        let hashes = try #require(metadata[NSStoreModelVersionHashesKey] as? [String: Data])
        #expect(hashes.mapValues { $0.map { String(format: "%02x", $0) }.joined() } == [
            "BusinessProfile": "e668a533dafa12cc1690dcdbaf3cdecce30c542407f7c4cf928f7fa89fea8a90",
            "Client": "7920585eac32df70e6f2679c9a6302bb21c946377eb4cf414b7659aaa2eceee2",
            "Invoice": "343284883cede7ab296b74bdc92ce9bc57c002bbaf62693d4530e89f28887057",
            "LineItem": "d9bc2a9d9670ccd9b6e78d295740cb32eb5f0ddbe63ba2e53dd8837788698f9c",
            "TaxRate": "ec90a5864723d60279baa760b2020243c88779f5325dfdeac8a9b3de34a3ffdf",
        ])
    }

    @Test func `a version 1 store opens with its business, client and rate`() throws {
        let url = try temporaryStoreURL()
        try makeVersion1Store(at: url)
        let store = try open(url)

        let business = try #require(try store.mainContext.fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(business.name == "Feng Design")
        #expect(business.address == Self.address)
        #expect(business.paperSize == .letter)
        #expect(business.defaultAmountsAre == .inclusive)
        #expect(business.sendMethod == .otherApp)
        #expect(business.logoOriginalData == Data(repeating: 7, count: 300_000))
        #expect(business.logoCrop == LogoCrop(x: 0.1, y: 0.2, width: 0.5, height: 0.4))
        #expect(business.nextInvoiceNumber == "0044")
        #expect(business.setupFinishedAt == day(2026, 12, 1))
        #expect(business.defaultTaxRate?.name == "GST")
        #expect(business.defaultTaxRate?.percent == 15)
        #expect(business.defaultTaxRate?.secondPart?.percent == dec("9.975"))

        let client = try #require(try store.mainContext.fetch(FetchDescriptor<Client>()).first)
        #expect(client.email == "billing@northwind.example")
        #expect(client.address == Self.address)
        #expect(Set((client.invoices ?? []).map(\.number)) == ["INV-0042", "INV-0043"])
    }

    @Test func `a version 1 store's invoices keep their items, tax and what they were sent with`() throws {
        let url = try temporaryStoreURL()
        try makeVersion1Store(at: url)
        let store = try open(url)

        let invoices = try store.mainContext.fetch(FetchDescriptor<Invoice>(sortBy: [SortDescriptor(\.number)]))
        #expect(invoices.map(\.number) == ["INV-0042", "INV-0043"])
        let sent = try #require(invoices.first)
        #expect(sent.client?.name == "Northwind Studio")
        #expect(sent.amountsAre == .inclusive)
        #expect(sent.issueDate == day(2026, 12, 7))
        #expect(sent.sentAt == day(2026, 12, 7))
        #expect(sent.sentWith?.templateID == "modern")
        #expect(sent.sentWith?.client?.name == "Northwind as sent")
        #expect(sent.sentWith?.client?.address == Self.address)
        #expect(sent.sortedItems.map(\.itemDescription) == ["Brand identity design", "Words"])
        #expect(sent.sortedItems.map(\.frozenTaxParts) == [Self.quebec, nil])
        #expect(sent.sortedItems.map(\.taxRate?.percent) == [15, nil])
        #expect(sent.sortedItems.map(\.unitPrice) == [1800, dec("0.125")])
        #expect(try sent.totals().total.amount == 1925)

        let draft = try #require(invoices.last)
        #expect(draft.sentAt == nil)
        #expect(draft.sentWith == nil)
        #expect(draft.sortedItems.first?.taxRate?.lineItems?.count == 2)

        let items = try store.mainContext.fetch(FetchDescriptor<LineItem>())
        #expect(items.count == 3)
        #expect(items.map(\.name) == ["", "", ""])
    }

    @Test func `a migrated store takes names, and opens again with them`() throws {
        let url = try temporaryStoreURL()
        try makeVersion1Store(at: url)
        do {
            let store = try open(url)
            let item = try #require(try store.mainContext.fetch(FetchDescriptor<LineItem>()).first {
                $0.itemDescription == "Label illustration"
            })
            item.name = "Label"
            try store.mainContext.save()
        }
        let reopened = try open(url)
        let names = try reopened.mainContext.fetch(FetchDescriptor<LineItem>()).map(\.name)
        #expect(names.sorted() == ["", "", "Label"])
    }

    // MARK: Version 2

    /// A version 2 store with a sent invoice and a draft, made with the version 2 models only.
    private func makeVersion2Store(at url: URL) throws {
        let schema = Schema(versionedSchema: SchemaV2.self)
        let store = try ModelContainer(
            for: schema,
            configurations: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none),
        )
        let context = store.mainContext
        let rate = SchemaV2.TaxRate(name: "GST", percent: 5)
        rate.secondPart = Self.quebec.components.last
        context.insert(rate)
        let business = SchemaV2.BusinessProfile(name: "Feng Design")
        business.address = Self.address
        business.logoOriginalData = Data(repeating: 7, count: 300_000)
        business.logoProcessedData = Data(repeating: 8, count: 200_000)
        business.nextInvoiceNumber = "0044"
        business.setupFinishedAt = day(2026, 12, 1)
        context.insert(business)
        business.defaultTaxRate = rate
        let client = SchemaV2.Client(name: "Northwind Studio")
        context.insert(client)
        let invoice = SchemaV2.Invoice(number: "INV-0042")
        invoice.currencyCode = "AUD"
        invoice.sentAt = day(2026, 12, 7)
        invoice.sentWith = SentDetails(
            templateID: "modern", accentColor: "#0F766E", client: ClientSnapshot(of: Client(name: "Northwind as sent")),
        )
        context.insert(invoice)
        invoice.client = client
        let line = SchemaV2.LineItem(itemDescription: "One year")
        line.name = "Hosting"
        line.unitPrice = 240
        // As sent, before the rate gained its second part.
        line.frozenTaxParts = TaxRateParts(components: [TaxComponent(name: "GST", percent: 10)])
        context.insert(line)
        line.invoice = invoice
        line.taxRate = rate
        let draft = SchemaV2.Invoice(number: "INV-0043")
        draft.currencyCode = "AUD"
        context.insert(draft)
        draft.client = client
        let draftLine = SchemaV2.LineItem(itemDescription: "Words")
        draftLine.quantity = 1000
        draftLine.unitPrice = dec("0.125")
        context.insert(draftLine)
        draftLine.invoice = draft
        draftLine.taxRate = rate
        try context.save()
    }

    /// The hashes are from a store made by the app as it was with item names (commit ba2bdd8), which is on a phone.
    @Test func `the frozen version 2 is the one installed copies have`() throws {
        let url = try temporaryStoreURL()
        try makeVersion2Store(at: url)
        let metadata = try NSPersistentStoreCoordinator.metadataForPersistentStore(type: .sqlite, at: url)
        let hashes = try #require(metadata[NSStoreModelVersionHashesKey] as? [String: Data])
        #expect(hashes.mapValues { $0.map { String(format: "%02x", $0) }.joined() } == [
            "BusinessProfile": "e668a533dafa12cc1690dcdbaf3cdecce30c542407f7c4cf928f7fa89fea8a90",
            "Client": "7920585eac32df70e6f2679c9a6302bb21c946377eb4cf414b7659aaa2eceee2",
            "Invoice": "343284883cede7ab296b74bdc92ce9bc57c002bbaf62693d4530e89f28887057",
            "LineItem": "d01f7fe6b34295d6022dc810d159ef287a47150172cd56adffc2eed6518a3f36",
            "TaxRate": "ec90a5864723d60279baa760b2020243c88779f5325dfdeac8a9b3de34a3ffdf",
        ])
    }

    @Test func `a version 2 store keeps everything, starts with autosave on and no saved items, and takes some`(
    ) throws {
        let url = try temporaryStoreURL()
        try makeVersion2Store(at: url)
        do {
            let store = try open(url)
            let business = try #require(try store.mainContext.fetch(FetchDescriptor<BusinessProfile>()).first)
            #expect(business.name == "Feng Design")
            #expect(business.address == Self.address)
            #expect(business.autosavesItems)
            let rate = try #require(business.defaultTaxRate)
            #expect(rate.parts == Self.quebec)
            #expect(rate.lineItems?.count == 2)
            #expect(business.logoOriginalData == Data(repeating: 7, count: 300_000))
            #expect(business.logoProcessedData == Data(repeating: 8, count: 200_000))
            #expect(business.nextInvoiceNumber == "0044")

            let invoices = try store.mainContext.fetch(FetchDescriptor<Invoice>(sortBy: [SortDescriptor(\.number)]))
            #expect(invoices.map(\.number) == ["INV-0042", "INV-0043"])
            let draftLine = try #require(invoices.last?.sortedItems.first)
            #expect(draftLine.unitPrice == dec("0.125"))
            #expect(draftLine.frozenTaxParts == nil)
            #expect(draftLine.taxRate === rate)
            let invoice = try #require(invoices.first)
            #expect(invoice.sentWith?.templateID == "modern")
            #expect(invoice.sentWith?.client?.name == "Northwind as sent")
            #expect(invoice.sortedItems.first?.frozenTaxParts?.components.map(\.percent) == [10])
            #expect(invoice.client?.name == "Northwind Studio")
            #expect(invoice.sentAt == day(2026, 12, 7))
            #expect(invoice.sortedItems.map(\.name) == ["Hosting"])
            #expect(invoice.sortedItems.map(\.itemDescription) == ["One year"])
            #expect(try invoice.totals().total.amount == 264)

            #expect(SavedItem.all(in: store.mainContext).isEmpty, "old invoices aren't imported")
            savedItem("Hosting", 240, rate: rate, in: store)
            try store.mainContext.save()
        }
        let reopened = try open(url)
        let item = try #require(SavedItem.all(in: reopened.mainContext).first)
        #expect(item.name == "Hosting")
        #expect(item.taxRate?.savedItems?.count == 1)
    }
}
