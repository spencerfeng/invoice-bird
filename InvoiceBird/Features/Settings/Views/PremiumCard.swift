import SwiftUI

/// The free plan's Premium card (board Settings): Get Premium, and this month's free invoices with a bar. The
/// whole card opens Premium.
struct PremiumCard: View {
    let isPremium: Bool
    let used: String
    let progress: Double
    let onTap: () -> Void

    var body: some View {
        if isPremium {
            premium
        } else {
            free
        }
    }

    /// Board SettingsPremium: quiet, no counter and no upsell. (The iCloud sync switch comes with sync.)
    private var premium: some View {
        Card {
            HStack(spacing: 12) {
                star
                VStack(alignment: .leading, spacing: 2) {
                    Text("Invoice Bird Premium").font(.body.weight(.semibold))
                    Text("Unlimited invoices, all templates, iCloud sync")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                Spacer(minLength: 0)
                Text("Active")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.accent)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Theme.accent.opacity(0.12), in: .capsule)
            }
            .padding(Theme.rowPadding)
        }
        .accessibilityElement(children: .combine)
    }

    private var star: some View {
        Image(systemName: "star.fill")
            .font(.body)
            .foregroundStyle(Theme.onAccent)
            .frame(width: 40, height: 40)
            .background(Theme.accent, in: .rect(cornerRadius: 10))
            .accessibilityHidden(true)
    }

    private var free: some View {
        Button(action: onTap) {
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 12) {
                        star
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Get Premium").font(.body.weight(.semibold))
                            Text("Unlimited invoices, all templates, iCloud sync")
                                .font(.footnote)
                                .foregroundStyle(Theme.secondaryText)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(Theme.secondaryText)
                            .accessibilityHidden(true)
                    }
                    VStack(spacing: 6) {
                        HStack {
                            Text("Free invoices this month")
                                .foregroundStyle(Theme.secondaryText)
                            Spacer()
                            Text(verbatim: used).fontWeight(.semibold)
                        }
                        .font(.footnote)
                        ProgressView(value: progress)
                            .tint(Theme.accent)
                            .accessibilityHidden(true)
                    }
                }
                .padding(Theme.rowPadding)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
