import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// Sending (DESIGN.md, Send): the message, Mail's result, the share sheet's question, and the remembered choice.
@MainActor
struct SendInvoiceModelTests {
    private let fixtures = PDFFixtures.self

    private func model(
        _ invoice: Invoice,
        _ profile: BusinessProfile,
        in store: ModelContainer,
        mail: Bool = true,
    ) -> SendInvoiceModel {
        SendInvoiceModel(
            invoice: invoice,
            settings: profile,
            context: store.mainContext,
            canSendMail: mail,
            locale: fixtures.australia,
            calendar: sydney,
        ) { day(2026, 12, 9) }
    }

    @Test func `the email is pre-filled like the board`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        let send = model(invoice, profile, in: store)

        #expect(send.recipients == ["billing@northwind.example"])
        #expect(send.subject == "Invoice INV-0042 from Feng Design Studio")
        #expect(send.body == """
        Hi Northwind Studio team,

        Please find invoice INV-0042 for $2,580.00 AUD attached, due 21 Dec 2026.
        """, "the greeting on a line of its own")
        #expect(send.fileName == "INV-0042 Northwind Studio.pdf")

        invoice.client?.contactName = "Mia Chen"
        #expect(send.body.hasPrefix("Hi Mia,\n\nPlease find invoice INV-0042"))

        invoice.client = nil
        #expect(send.body.hasPrefix("Hello,\n\nPlease find invoice INV-0042"))
        #expect(send.recipients.isEmpty)
        #expect(send.fileName == "INV-0042.pdf")

        invoice.currencyCode = "USD"
        #expect(send.body.contains("for $2,580.00 USD attached"), "named as on the PDF, not USD 2,580.00")
    }

    @Test func `for another app the client's address is copied, as the share sheet can't fill in To`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        let send = model(invoice, profile, in: store)
        #expect(send.copiedText == "billing@northwind.example")

        invoice.client?.email = "   "
        #expect(send.copiedText.hasPrefix("Invoice INV-0042"), "a blank address is no address")
        invoice.client?.email = nil
        #expect(send.copiedText == """
        Invoice INV-0042 from Feng Design Studio

        Hi Northwind Studio team,

        Please find invoice INV-0042 for $2,580.00 AUD attached, due 21 Dec 2026.
        """, "with no address to paste, the subject and message instead")
    }

    @Test func `other mail apps get the message on one line, as Gmail runs lines together`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        let send = model(invoice, profile, in: store)

        #expect(send.sharedBody == """
        Hi Northwind Studio team, please find invoice INV-0042 for $2,580.00 AUD attached, due 21 Dec 2026.
        """)
        invoice.client?.contactName = "Mia Chen"
        #expect(send.sharedBody.hasPrefix("Hi Mia, please find invoice INV-0042"))
        invoice.client = nil
        #expect(send.sharedBody.hasPrefix("Hello, please find invoice INV-0042"))
    }

    @Test func `sending goes straight to the remembered way, and Send another way always asks`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)

        #expect(model(invoice, profile, in: store).firstStep(askingAgain: false) == .choose)

        profile.sendMethod = .appleMail
        #expect(model(invoice, profile, in: store).firstStep(askingAgain: false) == .mail)
        #expect(model(invoice, profile, in: store).firstStep(askingAgain: true) == .choose)
        #expect(
            model(invoice, profile, in: store, mail: false).firstStep(askingAgain: false) == .choose,
            "Mail isn't set up: ask, so the sheet says what another app needs (the address is copied)",
        )

        profile.sendMethod = .otherApp
        #expect(model(invoice, profile, in: store).firstStep(askingAgain: false) == .share)
        #expect(model(invoice, profile, in: store).step(for: .appleMail) == .mail)
    }

    @Test func `only Mail's sent marks the invoice sent, and a resend keeps the first sent date`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        let send = model(invoice, profile, in: store)

        try send.mailFinished(.cancelled)
        try send.mailFinished(.saved)
        #expect(invoice.sentAt == nil)
        #expect(throws: SendInvoiceModel.SendError.mailFailed) { try send.mailFinished(.failed) }

        try send.mailFinished(.sent)
        #expect(invoice.sentAt == day(2026, 12, 9))
        #expect(invoice.sentWith != nil)

        invoice.sentAt = day(2026, 12, 1)
        try send.mailFinished(.sent)
        #expect(invoice.sentAt == day(2026, 12, 1))
    }

    @Test func `after the share sheet, only Yes marks it sent`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)
        let send = model(invoice, profile, in: store)

        try send.answeredDidSend(false)
        #expect(invoice.sentAt == nil)
        try send.answeredDidSend(true)
        #expect(invoice.sentAt == day(2026, 12, 9))
    }

    @Test func `the choice starts as Mail, is remembered when asked, and falls back without Mail`() throws {
        let store = try emptyStore()
        let (invoice, profile) = fixtures.boardInvoice(in: store)

        let send = model(invoice, profile, in: store)
        #expect(send.method == .appleMail)
        send.method = .otherApp
        send.remembersChoice = true
        try send.rememberChoice()
        #expect(profile.sendMethod == .otherApp)
        #expect(model(invoice, profile, in: store).method == .otherApp)

        profile.sendMethod = .appleMail
        #expect(model(invoice, profile, in: store, mail: false).method == .otherApp)
    }
}
