import SwiftUI

/// "You're all set" (board OnboardDone): Create my first invoice, or Go to Invoices.
struct SetupDoneView: View {
    let summary: SetupSummary
    let onGoToInvoices: () -> Void
    let onCreateFirstInvoice: () -> Void

    var body: some View {
        SetupPage(horizontalPadding: 24, topPadding: 48) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: "checkmark")
                    .font(.system(size: 32, weight: .bold))
                    .foregroundStyle(Theme.onAccent)
                    .frame(width: 72, height: 72)
                    .background(Theme.accent, in: .circle)
                    .accessibilityHidden(true)
                Text("You're all set")
                    .font(.largeTitle.weight(.heavy))
                    .fontDesign(.rounded)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 28)
                Text("Your details are saved. You can change them any time in Settings.")
                    .font(.callout)
                    .lineSpacing(4)
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.top, 10)
                Card {
                    row("Business", summary.business)
                    CardDivider()
                    row("Currency", summary.currency)
                    CardDivider()
                    row("First invoice", summary.firstInvoice)
                    CardDivider()
                    row("Tax", summary.tax)
                }
                .padding(.top, 24)
            }
        } footer: {
            VStack(spacing: 10) {
                MainActionButton(title: "Create my first invoice", action: onCreateFirstInvoice)
                SecondaryActionButton(title: "Go to Invoices", action: onGoToInvoices)
            }
        }
    }

    private func row(_ label: LocalizedStringKey, _ value: String) -> some View {
        CardRow {
            Text(label)
            Spacer()
            Text(verbatim: value)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
    @MainActor @ViewBuilder private func previewDone() -> some View {
        let context = AppModelContainer.preview.mainContext
        if
            let profile = try? BusinessProfile.current(in: context),
            let summary = try? SetupSummary(profile: profile, in: context)
        {
            SetupDoneView(summary: summary, onGoToInvoices: {}, onCreateFirstInvoice: {})
        }
    }

    #Preview("You're all set") {
        previewDone()
    }

    #Preview("You're all set, dark") {
        previewDone()
            .preferredColorScheme(.dark)
    }
#endif
