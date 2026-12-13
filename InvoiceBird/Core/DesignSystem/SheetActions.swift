import SwiftUI

extension View {
    /// The ✕ / ✓ header of a sheet (New client, Edit rate, Add item, Adjust logo): 44 pt glass circles, ✕ to
    /// discard, ✓ in the accent to save, greyed while `canConfirm` is false. The sheet saves only on ✓.
    func sheetActions(
        confirmTitle: LocalizedStringKey = "Save",
        canConfirm: Bool,
        onCancel: @escaping () -> Void,
        onConfirm: @escaping () -> Void,
    ) -> some View {
        toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel", systemImage: "xmark", role: .cancel, action: onCancel)
                    .tint(.primary)
            }
            ToolbarItem(placement: .confirmationAction) {
                Button(confirmTitle, systemImage: "checkmark", role: .confirm, action: onConfirm)
                    .buttonStyle(.glassProminent)
                    .disabled(!canConfirm)
            }
        }
    }

    /// Edit and ⋯ sharing one glass capsule in the bar, as on the invoice detail screen.
    func editAndMore(onEdit: @escaping () -> Void, @ViewBuilder more: @escaping () -> some View) -> some View {
        toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button("Edit", action: onEdit)
                Menu("More", systemImage: "ellipsis", content: more)
            }
        }
    }

    /// Asks before a destructive action (DESIGN.md: always confirmed, destructive option first). `title` names
    /// the action; `message` says exactly what happens.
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
