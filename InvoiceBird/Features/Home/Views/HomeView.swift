import InvoiceKit
import SwiftData
import SwiftUI

/// Home, the first tab and where the app opens (decided with Spencer, 2026-12-20): + for a new invoice, then
/// Outstanding, Overdue and Drafts over all time, then Collected with its period menu and By month, whose rows sit in
/// two columns on the iPhone Duo's inner screen (`HomeLayout`). With no invoices at all it says how to make the first
/// one instead.
struct HomeView: View {
    @Query private var invoices: [Invoice]
    @Query private var profiles: [BusinessProfile]
    @Environment(\.modelContext) private var context
    /// Nil in previews; set at the root, where setup's "Create My First Invoice" asks for a new invoice and the tiles
    /// open Invoices.
    @Environment(AppNavigation.self) private var navigation: AppNavigation?
    @State private var creatingInvoice = false
    /// Kept current, so Overdue and the chart's current month move on while the app stays open.
    @State private var today = Date.now
    /// Home's width, which decides whether By month's rows fit in two columns.
    @State private var width: CGFloat = 0
    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        NavigationStack {
            Group {
                if invoices.isEmpty {
                    NoInvoicesView()
                } else {
                    content
                }
            }
            .screenTitle("Home", plusLabel: "New Invoice", showsPlus: profiles.current != nil) {
                creatingInvoice = true
            }
            .yourBusinessDestination(profiles.current, context: context)
        }
        .task {
            if navigation?.takeNewInvoiceRequest() == true, profiles.current != nil {
                creatingInvoice = true
            }
        }
        .keepsCurrentDay($today)
        .newInvoiceFlow(isRequested: $creatingInvoice)
    }

    private var content: some View {
        let currency = profiles.current.flatMap { Currency(code: $0.currencyCode) }
        let summary = HomeSummary(invoices: invoices, yourCurrency: currency, today: today, calendar: .current)
        return ScrollView {
            VStack(spacing: 24) {
                HomeTiles(summary: summary) { chip in
                    navigation?.showInvoices(chip)
                }
                if let collected {
                    CollectedSection(card: collected, width: width)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            .padding(.bottom, 24)
            // Wider than other screens' readable width on the inner screen, so By month's two columns have room.
            .frame(maxWidth: sizeClass == .regular ? HomeLayout.maxWidth : .infinity)
            .frame(maxWidth: .infinity)
        }
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }

    /// What came in each month, in the business's currency.
    private var collected: CollectedCard? {
        profiles.current.flatMap { profile in
            CollectedCard(invoices: invoices, currencyCode: profile.currencyCode, today: today, calendar: .current)
        }
    }
}

#if DEBUG
    #Preview("Home, no invoices") {
        HomeView()
            .modelContainer(try! AppModelContainer.inMemory()) // swiftlint:disable:this force_try
    }

    #Preview("Home, no invoices, dark") {
        HomeView()
            .modelContainer(try! AppModelContainer.inMemory()) // swiftlint:disable:this force_try
            .preferredColorScheme(.dark)
    }

    #Preview("Home") {
        HomeView()
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Home, dark") {
        HomeView()
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }

    #Preview("Home, iPhone Duo unfolded", traits: .duoUnfolded) {
        HomeView()
            .modelContainer(AppModelContainer.preview)
            .duoUnfoldedSizeClasses()
    }
#endif
