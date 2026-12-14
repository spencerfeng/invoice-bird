import SwiftUI

/// Until phase 12 adds the purchase: what Premium will bring, and that it's coming.
struct PremiumSoonSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Spacer()
                CircleButton(title: "Close", systemImage: "xmark") { dismiss() }
            }
            Image(systemName: "star.fill")
                .font(.title2)
                .foregroundStyle(Theme.onAccent)
                .frame(width: 52, height: 52)
                .background(Theme.accent, in: .rect(cornerRadius: 14))
                .accessibilityHidden(true)
            Text("Invoice Bird Premium")
                .font(.title2.bold())
                .fontDesign(.rounded)
                .accessibilityAddTraits(.isHeader)
            Text("""
            Premium is coming in a later update: unlimited invoices, all 6 templates and iCloud sync, \
            with one purchase.
            """)
            .foregroundStyle(Theme.secondaryText)
            Spacer(minLength: 0)
        }
        .padding(20)
        .presentationDetents([.medium])
        .background(Theme.card)
    }
}

#Preview("Premium soon") {
    PremiumSoonSheet()
}

#Preview("Premium soon, dark") {
    PremiumSoonSheet()
        .preferredColorScheme(.dark)
}
