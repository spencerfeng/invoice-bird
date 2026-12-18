import SwiftUI

extension View {
    /// Bar buttons are black (the text colour, white in dark mode) on the glass, as in Mail (DESIGN.md, decided
    /// with Spencer 2026-12-18). Teal is kept for the one main action: ✓ and the main button.
    func barButtonColour() -> some View {
        tint(.primary)
    }

    /// The system close ✕ for a sheet that only shows or chooses something (nothing to lose), on the left of its
    /// bar like the ✕ of a ✕ / ✓ sheet. A ✕ / ✓ sheet's ✕ is Cancel instead (``sheetActions``): it throws changes
    /// away, and VoiceOver says so.
    func closeButtonInBar() -> some View {
        toolbar {
            ToolbarItem(placement: .cancellationAction) {
                CloseButton()
            }
        }
    }
}

private struct CloseButton: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button(role: .close) { dismiss() }
            .barButtonColour()
    }
}
