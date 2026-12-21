import SwiftData
import SwiftUI

/// The thanks screen (board PremiumThanks), shown once after a purchase or restore: what's unlocked, choosing a
/// template, the iCloud sync switch and status, and Done.
struct PremiumThanksView: View {
    let welcome: PremiumAccess.Welcome
    /// Choose, beside All 6 templates: not when the template picker is underneath.
    var offersTemplateChoice = true
    @Bindable var sync = ICloudSync.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query private var profiles: [BusinessProfile]

    var body: some View {
        ScrollView {
            VStack(spacing: 22) {
                header
                VStack(spacing: 0) {
                    SectionCaption(text: String(localized: "Now unlocked"))
                    Card {
                        VStack(spacing: 0) {
                            UnlockedRow(title: "Unlimited invoices", detail: "No monthly limit any more.")
                            CardDivider()
                            UnlockedRow(title: "All 6 templates", detail: "Pick one in Settings › Template.") {
                                if offersTemplateChoice, let settings = profiles.current {
                                    NavigationLink("Choose") {
                                        TemplatePickerView(settings: settings, context: context)
                                    }
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(Theme.accent)
                                }
                            }
                            CardDivider()
                            UnlockedRow(title: "iCloud sync and backup") {
                                SyncStatusText(sync: sync, saysOn: true)
                            } trailing: {
                                Toggle("iCloud sync and backup", isOn: $sync.isOn)
                                    .labelsHidden()
                                    .tint(Theme.accent)
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 48)
            .padding(.bottom, 20)
        }
        .background(Theme.background)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 10) {
                // PremiumSheet clears the welcome once it has gone.
                MainActionButton(title: "Done") { dismiss() }
                Text("Premium is yours to keep. It comes back on any iPhone signed in to the same Apple Account.")
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 8)
            .background(Theme.background)
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "star.fill")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 84, height: 84)
                .background(Theme.accent, in: .circle)
                .accessibilityHidden(true)
            Text(welcome == .restored ? "Premium Restored" : "You're Premium")
                .font(.title.bold())
                .fontDesign(.rounded)
                .accessibilityAddTraits(.isHeader)
            Text(welcome == .restored ?
                "Welcome back. Everything is unlocked on this iPhone." :
                "Thanks for supporting Invoice Bird. Everything is unlocked now.")
                .font(.callout)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
        }
    }
}

/// A check in the accent, what's unlocked and a line about it, and an optional action on the right.
private struct UnlockedRow<Detail: View, Trailing: View>: View {
    let title: LocalizedStringKey
    let detail: Detail
    let trailing: Trailing

    init(
        title: LocalizedStringKey,
        @ViewBuilder detail: () -> Detail,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() },
    ) {
        self.title = title
        self.detail = detail()
        self.trailing = trailing()
    }

    init(
        title: LocalizedStringKey,
        detail: LocalizedStringKey,
        @ViewBuilder trailing: () -> Trailing = { EmptyView() },
    ) where Detail == Text {
        self.init(title: title, detail: { Text(detail) }, trailing: trailing)
    }

    var body: some View {
        HStack(spacing: Theme.rowSpacing) {
            Image(systemName: "checkmark")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 28, height: 28)
                .background(Theme.accent, in: .circle)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold))
                detail
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            Spacer(minLength: 0)
            trailing
        }
        .padding(Theme.rowPadding)
    }
}

#if DEBUG
    #Preview("You're Premium") {
        PremiumThanksView(welcome: .purchased, sync: .preview)
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Premium restored, dark") {
        PremiumThanksView(welcome: .restored, sync: .preview)
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }
#endif
