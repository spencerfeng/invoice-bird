import SwiftUI

/// An action inside a list row: no background, just an accent label, red when destructive (DESIGN.md). In a List
/// the system already draws it that way, so this only fixes the role and label.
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
