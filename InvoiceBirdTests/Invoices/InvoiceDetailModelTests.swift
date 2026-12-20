import Foundation
@testable import Invoice_Bird
import InvoiceKit
import PDFKit
import SwiftData
import Testing

@MainActor
struct InvoiceDetailModelTests {
    private let australia = Locale(identifier: "en_AU")

    private func draft(in store: ModelContainer) -> (Invoice, BusinessProfile) {
        let profile = BusinessProfile(name: "Feng Design")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        store.mainContext.insert(profile)
        let client = Client(name: "Northwind Studio")
        store.mainContext.insert(client)
        let invoice = sampleInvoice(in: store) // INV-0042, issued 7 Dec, due 21 Dec 2026
        invoice.client = client
        invoice.addLine(LineItem(itemDescription: "Brand identity design", quantity: 1, unitPrice: 2580, taxRate: nil))
        invoice.createdAt = day(2026, 12, 7)
        return (invoice, profile)
    }

    private func detail(
        _ invoice: Invoice,
        _ profile: BusinessProfile,
        in store: ModelContainer,
        today: Date = day(2026, 12, 10),
    ) -> InvoiceDetailModel {
        InvoiceDetailModel(
            invoice: invoice,
            settings: profile,
            context: store.mainContext,
            calendar: sydney,
            locale: australia,
        ) { today }
    }

    @Test func `the header reads like the board`() throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)
        let model = detail(invoice, profile, in: store)

        #expect(model.heading == "INV-0042 · Northwind Studio")
        #expect(model.total == "$2,580.00")
        #expect(model.dueLine == "Due 21 Dec 2026 · Net 14")
        #expect(model.status == .draft)
    }

    @Test func `the buttons follow the status`() throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)

        var model = detail(invoice, profile, in: store)
        #expect(model.mainStatusAction == .markSent)
        #expect(model.menuActions == [.markSent, .delete])
        #expect(model.canEdit)

        invoice.sentAt = day(2026, 12, 7)
        model = detail(invoice, profile, in: store)
        #expect(model.mainStatusAction == .markPaid)
        #expect(model.menuActions == [.markNotSent, .void])
        #expect(model.canEdit)

        model = detail(invoice, profile, in: store, today: day(2026, 12, 30))
        #expect(model.status == .overdue)
        #expect(model.mainStatusAction == .markPaid)

        invoice.paidAt = day(2026, 12, 20)
        model = detail(invoice, profile, in: store)
        #expect(model.mainStatusAction == .markUnpaid)
        #expect(model.menuActions.isEmpty)
        #expect(model.canEdit == false)

        invoice.paidAt = nil
        invoice.voidedAt = day(2026, 12, 20)
        model = detail(invoice, profile, in: store)
        #expect(model.mainStatusAction == nil)
        #expect(model.menuActions.isEmpty)
        #expect(model.canEdit == false)
    }

    @Test func `the buttons do what they say, and Activity keeps the story`() throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)
        let model = detail(invoice, profile, in: store)
        #expect(model.activity.map(\.label) == ["Created"])

        try model.perform(.markSent, at: day(2026, 12, 8))
        #expect(invoice.sentAt == day(2026, 12, 8))
        #expect(invoice.sentWith?.client?.name == "Northwind Studio")

        invoice.updatedAt = day(2026, 12, 9)
        try model.perform(.markPaid, at: day(2026, 12, 20))
        #expect(invoice.paidAt == day(2026, 12, 20))
        #expect(model.activity.map(\.label) == ["Created", "Sent", "Edited", "Paid"])

        try model.perform(.markUnpaid, at: day(2026, 12, 21))
        #expect(invoice.paidAt == nil)
        try model.perform(.void, at: day(2026, 12, 22))
        #expect(model.activity.map(\.label) == ["Created", "Sent", "Edited", "Voided"])
        #expect(store.mainContext.hasChanges == false)
    }

    @Test func `deleting a draft removes it`() throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)
        try detail(invoice, profile, in: store).perform(.delete, at: day(2026, 12, 8))
        #expect(try store.mainContext.fetch(FetchDescriptor<Invoice>()).isEmpty)
    }

    @Test func `the address hint shows until there's an address or it's dismissed for good`() throws {
        let store = try emptyStore()
        let (_, profile) = draft(in: store)
        let suite = "AddressHint-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { UserDefaults.standard.removePersistentDomain(forName: suite) }

        #expect(AddressHint(settings: profile, defaults: defaults).isShown)
        profile.address = PostalAddress(street: "  ")
        #expect(AddressHint(settings: profile, defaults: defaults).isShown)

        AddressHint(settings: profile, defaults: defaults).dismiss()
        #expect(AddressHint(settings: profile, defaults: defaults).isShown == false)

        let fresh = try #require(UserDefaults(suiteName: suite + "-2"))
        defer { UserDefaults.standard.removePersistentDomain(forName: suite + "-2") }
        profile.address = PostalAddress(street: "12 Wharf Rd", city: "Balmain")
        #expect(AddressHint(settings: profile, defaults: fresh).isShown == false)
    }

    @Test func `delete and void say the invoice still counts, if it was made this month`() throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)
        #expect(detail(invoice, profile, in: store)
            .freePlanNote == "It will still count as 1 of your 2 free invoices this month.")
        #expect(detail(invoice, profile, in: store, today: day(2027, 1, 5)).freePlanNote == nil)
    }

    @Test func `on Premium delete and void say nothing about free invoices`() throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)
        let premium = InvoiceDetailModel(
            invoice: invoice,
            settings: profile,
            context: store.mainContext,
            calendar: sydney,
            locale: australia,
            isPremium: true,
        ) { day(2026, 12, 10) }
        #expect(premium.freePlanNote == nil)
    }

    @Test func `an open screen keeps up with the clock, so Sent turns Overdue after the due date`() throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)
        invoice.sentAt = day(2026, 12, 7)
        var now = day(2026, 12, 21)
        let model = InvoiceDetailModel(
            invoice: invoice,
            settings: profile,
            context: store.mainContext,
            calendar: sydney,
            locale: australia,
        ) { now }
        #expect(model.status == .sent)

        now = day(2026, 12, 22)
        #expect(model.status == .overdue)
    }

    @Test func `the preview is the real PDF, redrawn on request so it never goes stale`() throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)
        let model = detail(invoice, profile, in: store)

        let first = try #require(model.pdf)
        #expect(first.pageCount == 1)
        #expect(first.file?.lastPathComponent == "INV-0042 Northwind Studio.pdf")
        #expect(model.previewCaption == "Tap to preview the full PDF · A4 · 1 page")
        #expect(PDFDocument(data: first.data)?.string?.contains("Northwind Studio") == true)

        invoice.client?.name = "Northwind Labs"
        model.redrawPDF()
        let text = try #require(model.pdf.flatMap { PDFDocument(data: $0.data)?.string })
        #expect(text.contains("Northwind Labs"))
    }

    @Test func `the preview page is drawn for the screen's scale at the largest size it's shown, so it stays sharp`(
    ) throws {
        let store = try emptyStore()
        let (invoice, profile) = draft(in: store)
        let model = detail(invoice, profile, in: store)

        model.previewScale = 3
        model.redrawPDF()
        let page = try #require(model.pdf?.firstPage)
        #expect(page.size.width == InvoiceDetailLayout.widePageWidth)
        #expect(page.scale == 3)
        #expect(page.cgImage?.width == Int(InvoiceDetailLayout.widePageWidth * 3))
    }
}
