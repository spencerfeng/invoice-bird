import SwiftUI

/// What Settings, the template picker and (in slice B) New invoice open: the Premium screen, which turns into
/// You're Premium once a purchase or restore works, in the same sheet.
struct PremiumSheet: View {
    /// You're Premium offers Choose for a template; not when the sheet was opened from the template picker,
    /// which is right underneath.
    var offersTemplateChoice = true
    var access = PremiumAccess.shared

    var body: some View {
        NavigationStack {
            Group {
                if let welcome = access.welcome {
                    PremiumThanksView(welcome: welcome, offersTemplateChoice: offersTemplateChoice)
                } else {
                    PremiumView(access: access)
                }
            }
            .toolbarVisibility(.hidden, for: .navigationBar)
        }
        // Seen once, however the sheet closes: Done, or swiped away. Cleared only once it's gone, so the sheet
        // never shows the Premium screen again on its way down.
        .onDisappear {
            if access.welcome != nil {
                access.welcomeShown()
            }
        }
    }
}

#if DEBUG
    #Preview("Premium sheet") {
        PremiumSheet(access: .preview)
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Premium sheet, dark") {
        PremiumSheet(access: .preview)
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }
#endif
