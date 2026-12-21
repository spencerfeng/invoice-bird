import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Settings (board Settings): the rows' values, and the settings they change.
@MainActor
struct SettingsModelTests {
    private let australia = Locale(identifier: "en_AU")

    /// The board's business: Australian, AUD, INV-0042 next, exclusive of tax, GST 10% by default, Net 14.
    private func boardProfile(in store: ModelContainer) -> BusinessProfile {
        let profile = BusinessProfile(name: "Feng Design Studio")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        profile.nextInvoiceNumber = "0042"
        let gst = TaxRate(name: "GST", percent: 10)
        store.mainContext.insert(gst)
        profile.defaultTaxRate = gst
        store.mainContext.insert(profile)
        return profile
    }

    private func settings(
        _ profile: BusinessProfile,
        in store: ModelContainer,
        today: Date = day(2026, 12, 15),
        counter: FreeInvoiceCounter = FreeInvoiceCounter(stores: [MemoryCountStore()], calendar: sydney),
    ) -> SettingsModel {
        SettingsModel(
            settings: profile,
            context: store.mainContext,
            locale: australia,
            calendar: sydney,
            counter: counter,
        ) { today }
    }

    @Test func `the rows read like the board`() throws {
        let store = try emptyStore()
        let profile = boardProfile(in: store)
        let model = settings(profile, in: store)

        #expect(model.numberFormat == "INV-0042")
        #expect(model.currency == "AUD $")
        #expect(model.amountsAre == "Exclusive of tax")
        #expect(model.tax == "GST 10%")
        #expect(model.paymentTerms == "Net 14")
        #expect(model.template == "Classic")
        #expect(model.paperSize == "A4")
        #expect(model.sendWith == "Ask each time")
    }

    @Test func `the free plan's card counts this month's new invoices`() throws {
        let store = try emptyStore()
        let profile = boardProfile(in: store)
        let lastMonth = Invoice(
            number: "INV-0040",
            currencyCode: "AUD",
            issueDate: day(2026, 11, 30),
            dueDate: day(2026, 12, 14),
        )
        lastMonth.createdAt = day(2026, 11, 30)
        let thisMonth = Invoice(
            number: "INV-0041",
            currencyCode: "AUD",
            issueDate: day(2026, 12, 2),
            dueDate: day(2026, 12, 16),
        )
        thisMonth.createdAt = day(2026, 12, 2)
        [lastMonth, thisMonth].forEach(store.mainContext.insert)

        let model = settings(profile, in: store)
        #expect(model.freeInvoicesUsed == 1)
        #expect(model.freeInvoicesLine == "1 of 2")
        #expect(model.freeInvoicesProgress == 0.5)

        for number in 2 ... 3 {
            let more = Invoice(
                number: "INV-004\(number)",
                currencyCode: "AUD",
                issueDate: day(2026, 12, 3),
                dueDate: day(2026, 12, 17),
            )
            more.createdAt = day(2026, 12, 3)
            store.mainContext.insert(more)
        }
        #expect(model.freeInvoicesLine == "2 of 2", "never more than the limit")
        #expect(model.freeInvoicesProgress == 1)
    }

    @Test func `a deleted invoice still shows on the free plan's card`() throws {
        let store = try emptyStore()
        let profile = boardProfile(in: store)
        let counter = FreeInvoiceCounter(stores: [MemoryCountStore()], calendar: sydney)
        let made = Invoice(
            number: "INV-0041",
            currencyCode: "AUD",
            issueDate: day(2026, 12, 2),
            dueDate: day(2026, 12, 16),
        )
        made.createdAt = day(2026, 12, 2)
        store.mainContext.insert(made)
        counter.record(made)
        store.mainContext.delete(made)

        #expect(settings(profile, in: store, counter: counter).freeInvoicesLine == "1 of 2")
    }

    @Test func `the number format shows the next number, skipping numbers already used`() throws {
        let store = try emptyStore()
        let profile = boardProfile(in: store)
        let format = NumberFormatModel(settings: profile, context: store.mainContext)
        #expect(format.prefix == "INV-")
        #expect(format.nextNumber == "0042")
        #expect(format.preview == "INV-0042")

        format.prefix = "FD-"
        format.nextNumber = "1042"
        #expect(format.preview == "FD-1042")

        store.mainContext.insert(Invoice(number: "FD-1042", currencyCode: "AUD", issueDate: .now, dueDate: .now))
        #expect(format.preview == "FD-1043")
        #expect(format.note == "FD-1042 is already used, so the next invoice is FD-1043.")

        format.nextNumber = "10a"
        #expect(format.error == "Use digits only, like 0042.")
        #expect(throws: NumberFormatModel.FormatError.notDigits) { try format.save() }

        format.nextNumber = "0100"
        try format.save()
        #expect(profile.numberPrefix == "FD-")
        #expect(profile.nextInvoiceNumber == "0100")
        #expect(store.mainContext.hasChanges == false)
    }

    @Test func `each row changes its setting for new invoices, saved at once`() throws {
        let store = try emptyStore()
        let profile = boardProfile(in: store)
        let model = settings(profile, in: store)

        try model.setCurrency("NZD")
        try model.setAmountsAre(.inclusive)
        try model.setPaymentTerms(30)
        try model.setPaperSize(.letter)
        try model.setSendWith(.otherApp)
        #expect(store.mainContext.hasChanges == false)

        #expect(model.currency == "NZD")
        #expect(model.amountsAre == "Inclusive of tax")
        #expect(model.paymentTerms == "Net 30")
        #expect(model.paperSize == "Letter")
        #expect(model.sendWith == "Another email app")

        let invoice = try Invoice.makeNew(
            in: store.mainContext,
            settings: profile,
            today: day(2026, 12, 15),
            calendar: sydney,
        )
        #expect(invoice.currencyCode == "NZD")
        #expect(invoice.amountsAre == .inclusive)
        #expect(invoice.dueDate == day(2027, 1, 14))

        try model.setPaymentTerms(0)
        #expect(model.paymentTerms == "Due on receipt")
        try model.setSendWith(nil)
        #expect(model.sendWith == "Ask each time")
    }

    @Test func `the choices offered: payment terms, and every real currency with yours first`() throws {
        let store = try emptyStore()
        let model = settings(boardProfile(in: store), in: store)

        #expect(SettingsModel.paymentTermsChoices == [0, 7, 14, 30, 60])
        let currencies = model.currencyChoices
        #expect(currencies.first == "AUD")
        #expect(currencies.contains("USD"))
        #expect(currencies.contains("XAU") == false)
        #expect(Set(currencies).count == currencies.count)
    }

    @Test func `the Amounts are row offers exclusive or inclusive, and reads No tax while not registered`() throws {
        let store = try emptyStore()
        let profile = boardProfile(in: store)
        let model = settings(profile, in: store)
        #expect(model.amountsChoices.map(\.title) == ["Exclusive of tax", "Inclusive of tax"])
        #expect(model.canChangeAmountsAre)

        profile.notRegistered = true
        #expect(model.amountsAre == "No tax")
        #expect(model.canChangeAmountsAre == false)
    }

    @Test func `the Send with row offers asking each time, Apple Mail or another email app`() throws {
        let store = try emptyStore()
        let model = settings(boardProfile(in: store), in: store)
        #expect(model.sendWithChoices.map(\.title) == ["Ask each time", "Apple Mail", "Another email app"])
        #expect(model.sendWithChoices.map(\.method) == [nil, .appleMail, .otherApp])
    }

    @Test func `the Template row shows what prints: Classic on the free plan, the choice on Premium`() throws {
        let store = try emptyStore()
        let profile = boardProfile(in: store)
        profile.templateID = "modern"
        #expect(SettingsModel(settings: profile, context: store.mainContext, isPremium: false).template == "Classic")
        #expect(SettingsModel(settings: profile, context: store.mainContext, isPremium: true).template == "Modern")
    }

    @Test func `the bottom line shows the app's version and build`() {
        let info: [String: Any] = ["CFBundleShortVersionString": "1.2.3", "CFBundleVersion": "456"]
        #expect(SettingsModel.versionLine(info: info) == "Version 1.2.3 (456)")
    }

    @Test func `a missing version or build shows a dash`() {
        #expect(SettingsModel.versionLine(info: nil) == "Version – (–)")
        #expect(SettingsModel.versionLine(info: ["CFBundleVersion": "7"]) == "Version – (7)")
    }
}
