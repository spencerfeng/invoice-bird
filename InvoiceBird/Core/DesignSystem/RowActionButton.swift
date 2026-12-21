import SwiftUI

/// An action in a list row: an accent label, red when destructive (DESIGN.md). Lists already draw it so; this sets the
/// role and label.
struct RowActionButton: View {
    let title: LocalizedStringKey
    var systemImage: String?
    var role: ButtonRole?
    let action: () -> Void

    var body: some View {
        Button(role: role, action: action) {
            if let systemImage {
                Label(title, systemImage: systemImage)
            } else {
                Text(title)
            }
        }
    }
}
