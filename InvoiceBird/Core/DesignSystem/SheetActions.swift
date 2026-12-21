import SwiftUI

extension View {
    /// A sheet's ✕ / ✓ header: 44 pt glass circles, ✕ discards, ✓ saves in the accent, greyed while `canConfirm` is
    /// false.
    func sheetActions(
        confirmTitle: LocalizedStringKey = "Save",
        canConfirm: Bool,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping () -> Void,
    ) -> some View {
        toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark", role: .cancel, action: onCancel)
                    .barButtonColour()
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(confirmTitle, systemImage: "checkmark", role: .confirm, action: onConfirm)
                    .buttonStyle(.glassProminent)
                    .disabled(!canConfirm)
            }
        }
    }

    /// Confirms a destructive action, destructive option first (DESIGN.md). `title` names the action; `message` says
    /// what happens.
    func confirmDestructive(
        _ title: LocalizedStringKey,
        isPresented: Binding<Bool>,
        message: LocalizedStringKey,
        action: @escaping () -> Void,
    ) -> some View {
        confirmationDialog(title, isPresented: isPresented, titleVisibility: .visible) {
            Button(title, role: .destructive, action: action)
        } message: {
            Text(message)
        }
    }
}
