@testable import Invoice_Bird
import SwiftData
import Testing

@MainActor
struct AppNavigationTests {
    @Test func `a new install shows setup`() throws {
        let store = try emptyStore()
        #expect(AppNavigation(context: store.mainContext).showsSetup)
    }

    @Test func `going to Invoices leaves setup for the Invoices tab`() throws {
        let store = try emptyStore()
        let navigation = AppNavigation(context: store.mainContext)
        navigation.selectedTab = .settings

        navigation.leaveSetup(to: .invoices)
        #expect(!navigation.showsSetup)
        #expect(navigation.selectedTab == .invoices)
    }

    @Test func `a finished setup opens straight to the tabs`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        profile.setupFinishedAt = day(2026, 12, 13)
        store.mainContext.insert(profile)
        try store.mainContext.save()
        #expect(!AppNavigation(context: store.mainContext).showsSetup)
    }

    @Test func `the debug switch shows setup even when it's finished`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        profile.setupFinishedAt = day(2026, 12, 13)
        store.mainContext.insert(profile)
        try store.mainContext.save()
        #expect(AppNavigation(context: store.mainContext, alwaysShowSetup: true).showsSetup)
    }
}
