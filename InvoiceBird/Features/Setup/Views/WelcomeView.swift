import SwiftUI

/// Setup step 0 (board Onboarding): what the app does, then Get Started.
struct WelcomeView: View {
    let onGetStarted: () -> Void
    /// The perk number circles (36 pt at the default text size), growing with the number inside.
    @ScaledMetric(relativeTo: .subheadline) private var perkCircle: CGFloat = 36

    private let perks: [LocalizedStringKey] = [
        "Add your clients and items",
        "Make a PDF invoice on your iPhone",
        "Email it, then mark it paid when the money arrives",
    ]

    var body: some View {
        SetupPage(page: 0, horizontalPadding: 24, topPadding: 36) {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: "doc.text")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(Theme.onAccent)
                    .frame(width: 72, height: 72)
                    .background(Theme.accent, in: .rect(cornerRadius: 22))
                    .accessibilityHidden(true)
                Text("Invoices done in a minute.")
                    .font(.largeTitle.weight(.heavy))
                    .fontDesign(.rounded)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.top, 28)
                Text(
                    "Create an invoice, turn it into a PDF on your iPhone and email it to your client. No account needed." // swiftlint:disable:this line_length
                )
                .font(.callout)
                .lineSpacing(4)
                .foregroundStyle(Theme.secondaryText)
                .padding(.top, 12)
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(perks.indices, id: \.self) { index in
                        HStack(spacing: 12) {
                            Text(verbatim: "\(index + 1)")
                                .font(.subheadline.weight(.heavy))
                                .foregroundStyle(Theme.accent)
                                .frame(width: perkCircle, height: perkCircle)
                                .background(Theme.field, in: .circle)
                                .accessibilityHidden(true)
                            Text(perks[index])
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }
                .padding(.top, 28)
            }
        } footer: {
            MainActionButton(title: "Get Started", action: onGetStarted)
        }
    }
}

#Preview("Welcome") {
    WelcomeView {}
}

#Preview("Welcome, dark") {
    WelcomeView {}
        .preferredColorScheme(.dark)
}
