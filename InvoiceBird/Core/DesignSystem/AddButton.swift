import SwiftUI

/// The + on a tab screen's title row (boards Invoices, Clients): a 44 pt accent circle.
struct AddButton: View {
    let title: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: "plus")
                .labelStyle(.iconOnly)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 44, height: 44)
                .background(Theme.accent, in: .circle)
        }
        .buttonStyle(.plain)
    }
}
