import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// ✓ on an invoice adds its new items to the saved list (DESIGN.md, Items).
extension InvoiceEditorModelTests {
    private func named(_ name: String, _ description: String = "", _ price: Decimal = 100) -> InvoiceEditorModel.Line {
        .init(name: name, description: description, quantity: 2, unitPrice: price, taxRate: nil)
    }

    private func ready(
        _ lines: [InvoiceEditorModel.Line],
        in store: ModelContainer,
    ) throws -> InvoiceEditorModel {
        let profile = try BusinessProfile.current(in: store.mainContext) ?? settings(in: store)
        let editor = InvoiceEditorModel(
            context: store.mainContext, settings: profile, today: day(2026, 12, 7), calendar: sydney,
        )
        editor.client = client(in: store)
        editor.lines = lines
        return editor
    }

    private func titles(in store: ModelContainer) -> [String] {
        SavedItem.all(in: store.mainContext).map(\.label.title)
    }

    @Test func `saving an invoice saves its items, with the price, Amounts are and tax they have there`() throws {
        let store = try emptyStore()
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        let editor = try ready([named("Hosting", "One year", 240), line("Permit", 3, 120)], in: store)
        editor.lines[0].taxRate = gst
        editor.amountsAre = .inclusive
        #expect(titles(in: store).isEmpty, "nothing until the invoice is saved")

        try editor.save(now: day(2026, 12, 7))

        let items = SavedItem.all(in: ModelContext(store))
        #expect(items.map(\.label.title) == ["Hosting", "Permit"])
        let hosting = try #require(items.first)
        #expect(hosting.itemDescription == "One year")
        #expect(hosting.unitPrice == 264)
        #expect(hosting.amountsAre == .inclusive)
        #expect(hosting.taxRate?.name == "GST")
        #expect(hosting.createdAt == day(2026, 12, 7))
        #expect(hosting.lastUsedAt == day(2026, 12, 7))
        #expect(items[1].name.isEmpty)
        #expect(items[1].taxRate == nil)
    }

    @Test func `one already saved isn't added again or changed, only marked as used`() throws {
        let store = try emptyStore()
        let hosting = savedItem("Hosting", description: "One year", 240, in: store)
        let permit = savedItem(description: "Permit", 120, in: store)

        try ready([named(" hosting ", "Two years", 400), named("PERMIT", "", 90)], in: store)
            .save(now: day(2026, 12, 7))

        #expect(titles(in: store) == ["Hosting", "Permit"])
        #expect(hosting.name == "Hosting")
        #expect(hosting.itemDescription == "One year")
        #expect(hosting.unitPrice == 240)
        #expect(hosting.createdAt == day(2026, 12, 1))
        #expect(hosting.lastUsedAt == day(2026, 12, 7))
        #expect(permit.lastUsedAt == day(2026, 12, 7))
    }

    @Test func `two new items with the same name save one, the first`() throws {
        let store = try emptyStore()
        try ready([named("Hosting", "", 240), named("hosting", "", 300)], in: store).save()
        #expect(SavedItem.all(in: store.mainContext).map(\.unitPrice) == [240])
    }

    @Test func `with autosave off nothing is added, but a saved item still counts as used`() throws {
        let store = try emptyStore()
        let hosting = savedItem("Hosting", 240, in: store)
        let editor = try ready([named("Hosting"), named("Logo")], in: store)
        editor.settings.autosavesItems = false
        try editor.save(now: day(2026, 12, 7))
        #expect(titles(in: store) == ["Hosting"])
        #expect(hosting.lastUsedAt == day(2026, 12, 7))
    }

    @Test func `editing an invoice saves only the items added in that edit`() throws {
        let store = try emptyStore()
        let first = try ready([named("Old"), named("Older")], in: store)
        first.settings.autosavesItems = false
        let invoice = try first.save(now: day(2026, 12, 1))
        first.settings.autosavesItems = true

        let edit = InvoiceEditorModel(context: store.mainContext, settings: first.settings, invoice: invoice)
        edit.lines[0].name = "Old, renamed"
        edit.upsert(named("New"))
        try edit.save(now: day(2026, 12, 7))

        #expect(titles(in: store) == ["New"])
    }

    @Test func `a duplicate's copied items aren't new; one added to it is`() throws {
        let store = try emptyStore()
        let first = try ready([named("Old")], in: store)
        first.settings.autosavesItems = false
        let invoice = try first.save(now: day(2026, 12, 1))
        first.settings.autosavesItems = true

        let copy = InvoiceEditorModel(
            context: store.mainContext, settings: first.settings, duplicating: invoice, today: day(2026, 12, 7),
        )
        copy.upsert(named("New"))
        try copy.save()

        #expect(titles(in: store) == ["New"])
    }

    @Test func `editing or deleting a saved item leaves invoices alone, and the other way round`() throws {
        let store = try emptyStore()
        let invoice = try ready([named("Hosting", "One year", 240)], in: store).save()
        let item = try #require(SavedItem.all(in: store.mainContext).first)
        let profile = try #require(try BusinessProfile.current(in: store.mainContext))

        let edit = InvoiceEditorModel(context: store.mainContext, settings: profile, invoice: invoice)
        edit.lines[0].unitPrice = 300
        try edit.save()
        #expect(item.unitPrice == 240)

        let form = SavedItemEditModel(item: item, settings: profile, context: store.mainContext)
        form.unitPrice = "500"
        try form.save()
        #expect(invoice.sortedItems.map(\.unitPrice) == [300])
        try form.delete()
        #expect(titles(in: store).isEmpty)
        #expect(invoice.sortedItems.map(\.name) == ["Hosting"])
    }

    /// A store that can't be written to, so every save fails.
    private func readOnlyStore() throws -> ModelContainer {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: "Test.store")
        func open(allowsSave: Bool) throws -> ModelContainer {
            try ModelContainer(for: AppModelContainer.schema, configurations: ModelConfiguration(
                schema: AppModelContainer.schema, url: url, allowsSave: allowsSave, cloudKitDatabase: .none,
            ))
        }
        let writable = try open(allowsSave: true)
        _ = settings(in: writable)
        _ = client(in: writable)
        savedItem("Hosting", 240, in: writable)
        try writable.mainContext.save()
        return try open(allowsSave: false)
    }

    @Test func `a save that fails leaves no invoice, saved item, use or taken number behind`() throws {
        let store = try readOnlyStore()
        let context = store.mainContext
        let profile = try #require(try BusinessProfile.current(in: context))
        let next = profile.nextInvoiceNumber
        let editor = InvoiceEditorModel(context: context, settings: profile, today: day(2026, 12, 7))
        editor.client = try context.fetch(FetchDescriptor<Client>()).first
        editor.lines = [named("Hosting"), named("Logo")]

        // Twice, as tapping again would.
        #expect(throws: (any Error).self) { try editor.save(now: day(2026, 12, 7)) }
        #expect(throws: (any Error).self) { try editor.save(now: day(2026, 12, 7)) }

        #expect(context.hasChanges == false)
        #expect(try context.fetch(FetchDescriptor<Invoice>()).isEmpty)
        #expect(titles(in: store) == ["Hosting"])
        #expect(SavedItem.all(in: context).first?.lastUsedAt == day(2026, 12, 1))
        #expect(profile.nextInvoiceNumber == next)
        #expect(editor.lines.map(\.name) == ["Hosting", "Logo"], "still there to try again")
        #expect(editor.client?.name.isEmpty == false)
    }
}
