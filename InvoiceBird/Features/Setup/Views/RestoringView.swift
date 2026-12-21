import SwiftUI

/// Restoring from iCloud… (DESIGN.md, iCloud sync): a new iPhone with Premium, before setup, while the business,
/// invoices and clients come down from iCloud. Set Up While Waiting starts setup so invoices can go out meanwhile;
/// it appears only after a while, so it isn't tapped a moment before the business arrives, and still gets the user
/// out if iCloud never answers.
struct RestoringView: View {
    /// How long before Set Up While Waiting appears: a normal restore has finished by then.
    var offerSetUpAfter: Duration = .seconds(15)
    /// Sync is in trouble: offered at once rather than after a while.
    var offersSetUpNow = false
    let onSetUpWhileWaiting: () -> Void
    @State private var offersSetUp = false
    @State private var confirmsSetUp = false

    private var showsSetUp: Bool {
        offersSetUp || offersSetUpNow
    }

    var body: some View {
        VStack(spacing: 14) {
            Spacer()
            Image(systemName: "icloud.and.arrow.down")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(Theme.onAccent)
                .frame(width: 84, height: 84)
                .background(Theme.accent, in: .circle)
                .accessibilityHidden(true)
            Text("Restoring from iCloud…")
                .font(.title.bold())
                .fontDesign(.rounded)
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)
            Text("Your business, invoices and clients are on their way from iCloud.")
                .font(.callout)
                .foregroundStyle(Theme.secondaryText)
                .multilineTextAlignment(.center)
            ProgressView()
                .padding(.top, 8)
            Spacer()
            // Their room is kept from the start, so nothing moves when they appear.
            VStack(spacing: 10) {
                Text("This can take a while on a slow connection.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
                    .multilineTextAlignment(.center)
                SecondaryActionButton(title: "Set Up While Waiting") { confirmsSetUp = true }
                    .disabled(!showsSetUp)
            }
            .opacity(showsSetUp ? 1 : 0)
            .accessibilityHidden(!showsSetUp)
            .animation(.default, value: offersSetUpNow)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.background)
        // What setting up while waiting means, said before it's chosen.
        .alert("Set Up While Waiting?", isPresented: $confirmsSetUp) {
            Button("Set Up", action: onSetUpWhileWaiting)
            Button("Keep Waiting", role: .cancel) {}
        } message: {
            Text(
                """
                You can send invoices while you wait. When your business arrives from iCloud, it replaces the one \
                you set up here. Invoices and clients from both are kept.

                To avoid repeating a number, start from the number after your last invoice.
                """
            )
        }
        .task {
            try? await Task.sleep(for: offerSetUpAfter)
            withAnimation { offersSetUp = true }
        }
    }
}

#Preview("Restoring from iCloud") {
    RestoringView {}
}

#Preview("Restoring from iCloud, Set up while waiting") {
    RestoringView(offerSetUpAfter: .zero) {}
}

#Preview("Restoring from iCloud, Set up while waiting, dark") {
    RestoringView(offerSetUpAfter: .zero) {}
        .preferredColorScheme(.dark)
}
