import SwiftUI

/// What Settings, the template picker and (in slice B) New invoice open: the Premium screen, which turns into
/// You're Premium once a purchase or restore works, in the same sheet.
struct PremiumSheet: View {
    /// You're Premium offers Choose for a template; not when the sheet was opened from the template picker,
    /// which is right underneath.
    var offersTemplateChoice = true
    /// Board PremiumLimit: opened by New invoice or Duplicate past the free plan's cap.
    var limitNote: PremiumLimitNote?
    var access = PremiumAccess.shared

    var body: some View {
        NavigationStack {
            Group {
                if let welcome = access.welcome {
                    // Done at the bottom closes it; no ✕.
                    PremiumThanksView(welcome: welcome, offersTemplateChoice: offersTemplateChoice)
                        .toolbarVisibility(.hidden, for: .navigationBar)
                } else {
                    PremiumView(access: access, limitNote: limitNote)
                }
            }
        }
        // Sync turning on with a purchase would close the sheet before You're Premium is seen.
        .holdsStore()
        // Seen once, however the sheet closes: Done, or swiped away. Cleared only once it's gone, so the sheet
        // never shows the Premium screen again on its way down.
        .onDisappear {
            if access.welcome != nil {
                access.welcomeShown()
            }
        }
    }
}

extension View {
    /// New invoice and Duplicate past the free plan's cap: the Premium screen, headed with this month's limit.
    func premiumLimitSheet(isPresented: Binding<Bool>) -> some View {
        sheet(isPresented: isPresented) {
            PremiumSheet(limitNote: PremiumLimitNote(today: .now, calendar: .current))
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
