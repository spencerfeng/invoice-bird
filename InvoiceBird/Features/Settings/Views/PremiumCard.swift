import SwiftUI

/// Settings' Premium card. Free (board Settings): the buy button, this month's free invoices with a bar, and local-only
/// status; the card opens Premium. Premium (board SettingsPremium): active, with the sync switch and status.
struct PremiumCard: View {
    let isPremium: Bool
    let used: String
    let progress: Double
    /// Premium's iCloud sync switch and status.
    @Bindable var sync: ICloudSync
    let onTap: () -> Void
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if isPremium {
            premium
        } else {
            free
        }
    }

    /// Board SettingsPremium: quiet, no counter and no upsell; the iCloud sync switch and when it last synced.
    private var premium: some View {
        Card {
            VStack(spacing: 0) {
                premiumHeader
                CardDivider()
                syncRow
            }
        }
    }

    private var premiumHeader: some View {
        header(Text("Invoice Bird Premium")) {
            Text("Active")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.accent)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Theme.accent.opacity(0.12), in: .capsule)
        }
        .padding(Theme.rowPadding)
        .accessibilityElement(children: .combine)
    }

    /// The star, title and summary, with the badge or chevron at the end. At accessibility sizes the text goes under
    /// the star and its trailing item, so the title has the card's full width and doesn't break mid-word.
    private func header(_ title: Text, @ViewBuilder trailing: () -> some View) -> some View {
        let text = VStack(alignment: .leading, spacing: 2) {
            title.font(.body.weight(.semibold))
            Text("Unlimited invoices, all templates, iCloud sync")
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
        }
        return Group {
            if ListRowLayout(typeSize) == .stacked {
                // The trailing item is an overlay so VoiceOver still reads it after the title, as side by side.
                VStack(alignment: .leading, spacing: 8) {
                    star
                    text
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .overlay(alignment: .topTrailing) {
                    trailing().frame(minHeight: 40)
                }
            } else {
                HStack(spacing: 12) {
                    star
                    text
                    Spacer(minLength: 0)
                    trailing()
                }
            }
        }
    }

    private var syncRow: some View {
        Toggle(isOn: $sync.isOn) {
            VStack(alignment: .leading, spacing: 2) {
                Text("iCloud sync")
                SyncStatusText(sync: sync)
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .tint(Theme.accent)
        .padding(Theme.rowPadding)
    }

    private var star: some View {
        Image(systemName: "star.fill")
            .font(.body)
            // Capped so the symbol stays inside its fixed tile.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundStyle(Theme.onAccent)
            .frame(width: 40, height: 40)
            .background(Theme.accent, in: .rect(cornerRadius: 10))
            .accessibilityHidden(true)
    }

    private var free: some View {
        Button(action: onTap) {
            Card {
                VStack(alignment: .leading, spacing: 12) {
                    header(Text("Get Premium")) {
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
                    // DESIGN.md, iCloud sync: on the free plan, data only comes back from an iPhone backup.
                    Label("Saved on this iPhone", systemImage: "iphone")
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                .padding(Theme.rowPadding)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}
