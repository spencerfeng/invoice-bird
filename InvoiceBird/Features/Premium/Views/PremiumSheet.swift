import SwiftUI

/// The Premium sheet from Settings, the template picker and new invoices; it turns into the thanks screen once a
/// purchase or restore works.
struct PremiumSheet: View {
    /// The thanks screen offers to choose a template, except when opened from the template picker underneath.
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
        // Seen once, however it closes. Cleared only once gone, so the sheet never flashes the Premium screen on its
        // way down.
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
