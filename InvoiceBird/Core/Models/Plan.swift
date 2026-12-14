import InvoiceKit

/// Free or Premium (DESIGN.md, Free and Premium). Everyone is on the free plan until phase 12 adds the purchase;
/// the free plan prints Classic in Ink.
enum Plan {
    static var isPremium: Bool {
        false
    }
}

extension Invoice {
    /// The template and colour (a hex, nil for Ink) an invoice prints before it's sent: its own choice, else
    /// Settings', on Premium; Classic in Ink on the free plan. Sending freezes exactly this.
    func draftLook(settings: BusinessProfile, isPremium: Bool) -> (template: InvoiceTemplate, accentColor: String?) {
        guard isPremium else { return (.classic, nil) }
        return (InvoiceTemplate(id: templateID ?? settings.templateID), settings.accentColor)
    }
}
