@testable import Invoice_Bird
import SwiftData
import Testing

@MainActor
struct SetupFlowTests {
    @Test func `before Welcome the restore check is asked, and until phase 12 it shows setup`() async throws {
        let store = try emptyStore()
        let flow = SetupFlow(context: store.mainContext)
        await flow.start()
        #expect(flow.step == .welcome)
        #expect(flow.isRestoring == false)
    }

    @Test func `a Premium user with iCloud data sees Restoring instead of setup`() async throws {
        let store = try emptyStore()
        let flow = SetupFlow(context: store.mainContext) { .restoreFromICloud }
        await flow.start()
        #expect(flow.isRestoring)
    }

    @Test func `the steps run Welcome, Your business, Tax, You're all set`() async throws {
        let store = try emptyStore()
        let flow = SetupFlow(context: store.mainContext)
        await flow.start()

        flow.getStarted()
        #expect(flow.step == .business)
        flow.businessSaved()
        #expect(flow.step == .tax)
        flow.back()
        #expect(flow.step == .business)
        flow.businessSaved()
        flow.taxFinished()
        #expect(flow.step == .done)
    }

    @Test func `back from Your business returns to Welcome`() async throws {
        let store = try emptyStore()
        let flow = SetupFlow(context: store.mainContext)
        await flow.start()
        flow.getStarted()
        flow.back()
        #expect(flow.step == .welcome)
    }

    @Test func `the debug switch starts at Welcome even after the business is saved`() async throws {
        let store = try emptyStore()
        store.mainContext.insert(BusinessProfile(name: "Feng Design"))
        try store.mainContext.save()
        let flow = SetupFlow(context: store.mainContext, alwaysStartAtWelcome: true)
        await flow.start()
        #expect(flow.step == .welcome)
    }
}
