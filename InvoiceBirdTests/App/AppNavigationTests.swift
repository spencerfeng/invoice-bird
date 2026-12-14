import Foundation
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

    @Test func `creating the first invoice leaves setup for Invoices and asks once for a new invoice`() throws {
        let store = try emptyStore()
        let navigation = AppNavigation(context: store.mainContext)
        #expect(navigation.takeNewInvoiceRequest() == false)

        navigation.leaveSetup(to: .invoices, creatingInvoice: true)

        #expect(!navigation.showsSetup)
        #expect(navigation.selectedTab == .invoices)
        #expect(navigation.takeNewInvoiceRequest())
        #expect(navigation.takeNewInvoiceRequest() == false)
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

/// Each test gets its own throwaway settings, removed again when the test ends.
@MainActor
final class DebugAlwaysShowSetupTests {
    private let suiteName = "DebugAlwaysShowSetupTests-\(UUID().uuidString)"
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: suiteName))
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }

    @Test func `setup isn't forced by default, so the app opens to its tabs`() {
        #expect(InvoiceBirdApp.alwaysShowSetup(in: defaults) == false)
    }

    @Test func `the launch argument can still turn it on`() {
        defaults.set(true, forKey: "DebugAlwaysShowSetup")
        #expect(InvoiceBirdApp.alwaysShowSetup(in: defaults))
    }
}
