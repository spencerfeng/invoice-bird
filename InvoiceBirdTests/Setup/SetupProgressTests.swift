@testable import Invoice_Bird
import SwiftData
import Testing

@MainActor
struct SetupProgressTests {
    @Test func `with nothing saved, setup starts at Welcome`() throws {
        let store = try emptyStore()
        #expect(try SetupProgress.resumeStep(in: store.mainContext) == .welcome)
    }

    @Test func `after the business is saved, setup reopens at Tax`() throws {
        let store = try emptyStore()
        store.mainContext.insert(BusinessProfile(name: "Feng Design"))
        try store.mainContext.save()
        #expect(try SetupProgress.resumeStep(in: store.mainContext) == .tax)
    }

    @Test func `once setup is finished, it isn't shown again`() throws {
        let store = try emptyStore()
        let profile = BusinessProfile(name: "Feng Design")
        profile.setupFinishedAt = day(2026, 12, 13)
        store.mainContext.insert(profile)
        try store.mainContext.save()
        #expect(try SetupProgress.resumeStep(in: store.mainContext) == nil)
    }
}
