import InvoiceKit

/// Free or Premium (DESIGN.md, Free and Premium): the free plan prints Classic in Ink. This is the one place that
/// rule lives.
enum Plan {
    /// Live: follows purchases, restores and refunds (``PremiumAccess``).
    @MainActor static var isPremium: Bool {
        PremiumAccess.shared.isPremium
    }

    /// What prints for a chosen template and colour: the choice on Premium, Classic in Ink on the free plan.
    static func printed(_ chosen: InvoiceLook, isPremium: Bool) -> InvoiceLook {
        isPremium ? chosen : .classicInInk
    }
}

/// A PDF's template and accent colour (a hex; nil is Ink).
struct InvoiceLook: Equatable {
    var template: InvoiceTemplate
    var accentColor: String?

    static let classicInInk = InvoiceLook(template: .classic, accentColor: nil)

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
    /// What an invoice prints before it's sent: its own template, else Settings', in Settings' colour, as the plan
    /// allows. Sending freezes exactly this.
    func draftLook(settings: BusinessProfile, isPremium: Bool) -> InvoiceLook {
        let chosen = InvoiceLook(
            template: InvoiceTemplate(id: templateID ?? settings.templateID),
            accentColor: settings.accentColor,
        )
        return Plan.printed(chosen, isPremium: isPremium)
    }
}
