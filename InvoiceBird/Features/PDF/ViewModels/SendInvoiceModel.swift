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

    /// Send invoice goes straight to the remembered way; the first time, and Send another way…, ask. A remembered
    /// Apple Mail that isn't set up asks too, so the sheet says what another app needs (the address is copied).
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

    /// Copied when another app is chosen: the client's address, the one thing the share sheet can't fill in (the app
    /// gets the PDF and the message); with no address, the subject and message (decided with Spencer, 2026-12-19).
    var copiedText: String {
        recipients.isEmpty ? "\(subject)\n\n\(body)" : recipients.joined(separator: ", ")
    }

    /// "Invoice INV-0042 from Feng Design Studio".
    var subject: String {
        String(localized: "Invoice \(invoice.number) from \(settings.name)")
    }

    /// Apple Mail's, and the copy: "Hi Mia," on its own line, then "Please find invoice INV-0042 for $2,580.00 AUD
    /// attached, due 21 Dec 2026." The contact's first name when there is one, else the company's team. The amount
    /// names its currency, as the PDF does.
    var body: String {
        let message = String(localized: "Please find invoice \(invoice.number) for \(total) attached, due \(due).")
        return "\(greeting)\n\n\(message)"
    }

    /// Other mail apps', through the share sheet: the same on one line ("Hi Mia, please find invoice …"), as Gmail
    /// runs shared lines together, which left "Hi Mia, Please find…" (found with Spencer, 2026-12-19).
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
