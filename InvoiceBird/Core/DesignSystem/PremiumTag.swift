import SwiftUI

/// The boards' "★ Premium": a small star close to the word, in the accent, beside something the free plan can't use.
struct PremiumTag: View {
    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: "star.fill")
                .font(.system(size: 9, weight: .semibold))
                .imageScale(.small)
                .accessibilityHidden(true)
            Text("Premium")
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(Theme.accent)
    }
}
