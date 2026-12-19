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

    @Test func `going to Home leaves setup for the Home tab`() throws {
        let store = try emptyStore()
        let navigation = AppNavigation(context: store.mainContext)
        navigation.selectedTab = .settings

        navigation.leaveSetup()
        #expect(!navigation.showsSetup)
        #expect(navigation.selectedTab == .home)
    }

    @Test func `creating the first invoice leaves setup for Home and asks once for a new invoice`() throws {
        let store = try emptyStore()
        let navigation = AppNavigation(context: store.mainContext)
        #expect(navigation.takeNewInvoiceRequest() == false)

        navigation.leaveSetup(creatingInvoice: true)

        #expect(!navigation.showsSetup)
        #expect(navigation.selectedTab == .home)
        #expect(navigation.takeNewInvoiceRequest())
        #expect(navigation.takeNewInvoiceRequest() == false)
    }

    @Test func `a Home tile opens Invoices on its chip, asking once`() throws {
        let store = try emptyStore()
        let navigation = AppNavigation(context: store.mainContext)
        #expect(navigation.takeInvoiceFilterRequest() == nil)

        navigation.showInvoices(.overdue)

        #expect(navigation.selectedTab == .invoices)
        #expect(navigation.takeInvoiceFilterRequest() == .overdue)
        #expect(navigation.takeInvoiceFilterRequest() == nil)
    }

    @Test func `a finished setup opens straight to Home`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        profile.setupFinishedAt = day(2026, 12, 13)
        store.mainContext.insert(profile)
        try store.mainContext.save()
        let navigation = AppNavigation(context: store.mainContext)
        #expect(!navigation.showsSetup)
        #expect(navigation.selectedTab == .home)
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

/// A new iPhone with Premium (DESIGN.md, iCloud sync): before setup, Premium is checked, and if iCloud has the
/// business, "Restoring from iCloud…" shows until it arrives and setup is skipped.
@MainActor
struct RestoreFromICloudTests {
    /// Throwaway settings, so Set up while waiting in one test never reaches another.
    private let defaults: UserDefaults

    init() throws {
        let suite = "RestoreFromICloudTests-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
    }

    private func newInstall() throws -> (ModelContainer, AppNavigation) {
        let store = try emptyStore()
        return (store, AppNavigation(context: store.mainContext, defaults: defaults))
    }

    private func signals(
        known: Bool = true,
        premium: Bool = true,
        syncs: Bool = true,
        caughtUp: Bool = false,
        trouble: Bool = false,
        finishedAt: Date? = nil,
    ) -> RestoreSignals {
        RestoreSignals(
            premiumKnown: known,
            isPremium: premium,
            syncs: syncs,
            caughtUp: caughtUp,
            syncTrouble: trouble,
            businessFinishedAt: finishedAt,
        )
    }

    @Test func `a new install waits for the App Store before setup, then restores while Premium syncs`() throws {
        let (store, navigation) = try newInstall()
        #expect(navigation.restore == .checkingPremium)

        navigation.update(signals(known: false, premium: false))
        #expect(navigation.restore == .checkingPremium)

        navigation.update(signals())
        #expect(navigation.restore == .restoring)
        #expect(navigation.showsSetup)
        _ = store
    }

    @Test func `the business arriving from iCloud skips setup and opens Home`() throws {
        let (_, navigation) = try newInstall()
        navigation.selectedTab = .settings
        navigation.update(signals())

        navigation.update(signals(caughtUp: true, finishedAt: day(2026, 12, 1)))
        #expect(navigation.restore == nil)
        #expect(navigation.showsSetup == false)
        #expect(navigation.selectedTab == .home)
    }

    @Test(arguments: [
        ("free", false, true, false),
        ("sync off or signed out", true, false, false),
        ("nothing in iCloud", true, true, true),
    ])
    func `otherwise setup starts`(_: String, premium: Bool, syncs: Bool, caughtUp: Bool) throws {
        let (_, navigation) = try newInstall()
        navigation.update(signals(premium: premium, syncs: syncs, caughtUp: caughtUp))
        #expect(navigation.restore == nil)
        #expect(navigation.showsSetup)
    }

    @Test func `a business arriving from iCloud during setup ends it and opens Home`() throws {
        let store = try emptyStore()
        let navigation = AppNavigation(context: store.mainContext, defaults: defaults, now: day(2026, 12, 17))
        navigation.update(signals())
        navigation.setUpWhileWaiting()
        #expect(navigation.restore == nil)

        navigation.update(signals(caughtUp: true, finishedAt: day(2026, 12, 1)))
        #expect(navigation.showsSetup == false, "setup would save over the business that arrived")
        #expect(navigation.selectedTab == .home)
    }

    @Test func `finishing setup on this iPhone stays on You're all set`() throws {
        let store = try emptyStore()
        let navigation = AppNavigation(context: store.mainContext, defaults: defaults, now: day(2026, 12, 17))
        navigation.update(signals(premium: false))

        navigation.update(signals(premium: false, finishedAt: day(2026, 12, 17).addingTimeInterval(60)))
        #expect(navigation.showsSetup, "its own Go to Home leaves")
    }

    @Test func `after Set up while waiting, the business arriving from iCloud says it replaced the one set up here`(
    ) throws {
        let store = try emptyStore()
        let navigation = AppNavigation(context: store.mainContext, defaults: defaults, now: day(2026, 12, 17))
        navigation.update(signals())
        navigation.setUpWhileWaiting(now: day(2026, 12, 17).addingTimeInterval(15))

        let finishedHere = day(2026, 12, 17).addingTimeInterval(120)
        navigation.update(signals(caughtUp: true, finishedAt: finishedHere))
        #expect(navigation.showsBusinessArrived == false, "only the business set up here so far")

        navigation.update(signals(caughtUp: true, finishedAt: day(2026, 12, 1)))
        #expect(navigation.showsBusinessArrived)

        let nextLaunch = AppNavigation(context: store.mainContext, defaults: defaults)
        nextLaunch.update(signals(caughtUp: true, finishedAt: day(2026, 12, 1)))
        #expect(nextLaunch.showsBusinessArrived == false, "said once")
    }

    @Test func `a business arriving without Set up while waiting says nothing`() throws {
        let (_, navigation) = try newInstall()
        navigation.update(signals())
        navigation.update(signals(caughtUp: true, finishedAt: day(2026, 12, 1)))
        #expect(navigation.showsBusinessArrived == false, "nothing was set up here to replace")
    }

    @Test func `while sync is in trouble, Restoring stays and offers to set up while waiting at once`() throws {
        let (_, navigation) = try newInstall()
        navigation.update(signals())
        #expect(navigation.offersSetUpNow == false, "only after a while")

        navigation.update(signals(trouble: true))
        #expect(navigation.restore == .restoring, "sync retries by itself; the business may still come")
        #expect(navigation.offersSetUpNow, "so a broken sync is never a dead end")

        navigation.update(signals(caughtUp: true))
        #expect(navigation.restore == nil)
    }

    @Test func `setup part-way through on this iPhone carries on without restoring`() throws {
        let store = try emptyStore()
        store.mainContext.insert(BusinessProfile(name: "Feng Design"))
        try store.mainContext.save()
        #expect(AppNavigation(context: store.mainContext).restore == nil)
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
