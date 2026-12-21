import SwiftUI

extension View {
    /// Bar buttons use the text colour on glass, as in Mail (decided with Spencer, 2026-12-18). Teal is kept for ✓ and
    /// the main button.
    func barButtonColour() -> some View {
        tint(.primary)
    }

    /// The system ✕ for a sheet with nothing to lose, on the left like a ✕ / ✓ sheet's. A ✕ / ✓ sheet uses Cancel
    /// instead (``sheetActions``), which VoiceOver says discards.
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
