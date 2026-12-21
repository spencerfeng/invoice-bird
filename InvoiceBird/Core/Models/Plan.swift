import InvoiceKit

/// The one place the plan rule lives (DESIGN.md, Free and Premium): free prints Classic, in any colour (colours free
/// for everyone, decided with Spencer, 2026-12-19).
enum Plan {
    /// Live: follows purchases, restores and refunds (``PremiumAccess``).
    @MainActor static var isPremium: Bool {
        PremiumAccess.shared.isPremium
    }

    /// What prints: the choice on Premium; Classic in the chosen colour on free.
    static func printed(_ chosen: InvoiceLook, isPremium: Bool) -> InvoiceLook {
        isPremium ? chosen : InvoiceLook(template: .classic, accentColor: chosen.accentColor)
    }
}

/// A PDF's template and accent colour (a hex; nil is Ink).
struct InvoiceLook: Equatable {
    var template: InvoiceTemplate
    var accentColor: String?

    var accent: AccentColor {
        AccentColor.stored(accentColor)
    }
}

extension BusinessProfile {
    /// Settings' choice for new invoices, whether or not the plan prints it.
    var chosenLook: InvoiceLook {
        InvoiceLook(template: InvoiceTemplate(id: templateID), accentColor: accentColor)
    }

    /// What new invoices print.
    func printedLook(isPremium: Bool) -> InvoiceLook {
        Plan.printed(chosenLook, isPremium: isPremium)
    }
}

extension Invoice {
    /// What an unsent invoice prints: its template, else Settings', in Settings' colour, as the plan allows. Sending
    /// freezes exactly this.
    func draftLook(settings: BusinessProfile, isPremium: Bool) -> InvoiceLook {
        let chosen = InvoiceLook(
            template: InvoiceTemplate(id: templateID ?? settings.templateID),
            accentColor: settings.accentColor,
        )
        return Plan.printed(chosen, isPremium: isPremium)
    }
}
