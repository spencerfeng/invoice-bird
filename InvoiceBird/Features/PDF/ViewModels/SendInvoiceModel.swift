import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Send invoice (board SendSheet, DESIGN.md › Send): Apple Mail with the email pre-filled and the PDF attached,
/// or another email app through the share sheet. Mail says whether the email went out; other apps don't, so the
/// app asks.
@Observable
@MainActor
final class SendInvoiceModel {
    /// How Mail's composer finished.
    enum MailOutcome {
        case sent, saved, cancelled, failed
    }

    enum SendError: Error, Equatable {
        case mailFailed
    }

    /// What opens next: the Send sheet to choose, Mail's composer, or the share sheet.
    enum Step: Equatable {
        case choose, mail, share
    }

    var method: SendMethod
    var remembersChoice = true

    let invoice: Invoice
    private let settings: BusinessProfile
    private let canSendMail: Bool
    private let context: ModelContext
    private let locale: Locale
    private let calendar: Calendar
    private let now: () -> Date

    /// Starts on the remembered choice, else Mail; without Mail set up, the share sheet.
    init(
        invoice: Invoice,
        settings: BusinessProfile,
        context: ModelContext,
        canSendMail: Bool,
        locale: Locale = .current,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { .now },
    ) {
        self.invoice = invoice
        self.settings = settings
        self.context = context
        self.locale = locale
        self.calendar = calendar
        self.now = now
        self.canSendMail = canSendMail
        method = canSendMail ? settings.sendMethod ?? .appleMail : .otherApp
    }

    // MARK: The steps

    /// Send invoice goes straight to the remembered way; the first time, and Send another way…, ask.
    func firstStep(askingAgain: Bool) -> Step {
        settings.sendMethod == nil || askingAgain ? .choose : step(for: method)
    }

    /// Mail when it's chosen and set up, else the share sheet.
    func step(for method: SendMethod) -> Step {
        method == .appleMail && canSendMail ? .mail : .share
    }

    // MARK: The message

    var recipients: [String] {
        [invoice.client?.email].compactMap { $0?.nilIfBlank }
    }

    /// "Invoice INV-0042 from Feng Design Studio".
    var subject: String {
        String(localized: "Invoice \(invoice.number) from \(settings.name)")
    }

    /// "Hi Mia, please find invoice INV-0042 for $2,580.00 attached, due 21 Dec 2026." The contact's first name
    /// when there is one, else the company's team.
    var body: String {
        let total = (try? invoice.totals().total.text(locale: locale)) ?? ""
        let due = invoice.dueDate.formatted(Date.FormatStyle(
            date: .abbreviated,
            time: .omitted,
            locale: locale,
            calendar: calendar,
        ))
        let number = invoice.number
        if let first = invoice.client?.contactName?.split(separator: " ").first.map(String.init) {
            return String(localized: "Hi \(first), please find invoice \(number) for \(total) attached, due \(due).")
        }
        if let company = invoice.client?.name.nilIfBlank {
            return String(
                localized: "Hi \(company) team, please find invoice \(number) for \(total) attached, due \(due)."
            )
        }
        return String(localized: "Hello, please find invoice \(number) for \(total) attached, due \(due).")
    }

    /// "INV-0042 Northwind Studio.pdf", with characters a file name can't hold replaced.
    var fileName: String {
        Self.fileName(for: invoice)
    }

    static func fileName(for invoice: Invoice) -> String {
        let name = [invoice.number, invoice.client?.name].compactMap(\.self).joined(separator: " ")
        return String(name.map { "/\\:?%*|\"<>".contains($0) ? "-" : $0 }) + ".pdf"
    }

    // MARK: Results

    func mailFinished(_ outcome: MailOutcome) throws {
        switch outcome {
        case .sent: try markSentIfDraft()
        case .saved, .cancelled: break
        case .failed: throw SendError.mailFailed
        }
    }

    /// The share sheet's question: "Did you send INV-0042?"
    func answeredDidSend(_ sent: Bool) throws {
        if sent {
            try markSentIfDraft()
        }
    }

    /// "Remember my choice": the next Send invoice skips the choice.
    func rememberChoice() throws {
        if remembersChoice {
            settings.sendMethod = method
            try context.save()
        }
    }

    /// A resend keeps the first sent date.
    private func markSentIfDraft() throws {
        guard invoice.sentAt == nil else { return }
        try invoice.markSent(at: now(), settings: settings)
        try context.save()
    }
}
