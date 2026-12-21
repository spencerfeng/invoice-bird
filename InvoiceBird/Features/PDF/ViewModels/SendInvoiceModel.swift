import Foundation
import InvoiceKit
import Observation
import SwiftData

/// Sending (board SendSheet, DESIGN.md › Send): Apple Mail pre-filled with the PDF attached, or another app through the
/// share sheet. Mail reports whether it went; other apps don't, so the app asks.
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

    /// Sending uses the remembered way; the first time, or choosing another way, asks. A remembered Apple Mail that
    /// isn't set up asks too, so the sheet explains what another app needs.
    func firstStep(askingAgain: Bool) -> Step {
        let rememberedMailMissing = settings.sendMethod == .appleMail && !canSendMail
        return settings.sendMethod == nil || askingAgain || rememberedMailMissing ? .choose : step(for: method)
    }

    /// Mail when it's chosen and set up, else the share sheet.
    func step(for method: SendMethod) -> Step {
        method == .appleMail && canSendMail ? .mail : .share
    }

    // MARK: The message

    var recipients: [String] {
        [invoice.client?.email].compactMap { $0?.nilIfBlank }
    }

    /// Copied when another app is chosen: the client's address, which the share sheet can't fill; with no address, the
    /// subject and message (decided with Spencer, 2026-12-19).
    var copiedText: String {
        recipients.isEmpty ? "\(subject)\n\n\(body)" : recipients.joined(separator: ", ")
    }

    /// "Invoice INV-0042 from Feng Design Studio".
    var subject: String {
        String(localized: "Invoice \(invoice.number) from \(settings.name)")
    }

    /// Apple Mail's body, and the copy: a greeting line (the contact's first name, else the company's team), then the
    /// invoice, amount with its currency, and due date.
    var body: String {
        let message = String(localized: "Please find invoice \(invoice.number) for \(total) attached, due \(due).")
        return "\(greeting)\n\n\(message)"
    }

    /// Other apps' body, on one line: Gmail runs shared lines together, which left a capital after the comma (found
    /// with Spencer, 2026-12-19).
    var sharedBody: String {
        let message = String(
            localized: "please find invoice \(invoice.number) for \(total) attached, due \(due).",
            comment: "After the greeting, on the same line.",
        )
        return "\(greeting) \(message)"
    }

    /// "$2,580.00 AUD".
    private var total: String {
        (try? invoice.totals().total).map { total in
            String(
                localized: "\(total.textBesideCode(locale: locale)) \(total.currency.code)",
                comment: "An amount and its currency's code, such as $2,580.00 AUD.",
            )
        } ?? ""
    }

    /// "21 Dec 2026".
    private var due: String {
        invoice.dueDate.formatted(Date.FormatStyle(
            date: .abbreviated,
            time: .omitted,
            locale: locale,
            calendar: calendar,
        ))
    }

    /// "Hi Mia,", "Hi Northwind Studio team," or "Hello,".
    private var greeting: String {
        if let first = invoice.client?.contactName?.split(separator: " ").first.map(String.init) {
            return String(localized: "Hi \(first),")
        }
        if let company = invoice.client?.name.nilIfBlank {
            return String(localized: "Hi \(company) team,")
        }
        return String(localized: "Hello,")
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

    /// The answer to whether the user sent it from another app.
    func answeredDidSend(_ sent: Bool) throws {
        if sent {
            try markSentIfDraft()
        }
    }

    /// Remember my choice: the next send skips the choice.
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
