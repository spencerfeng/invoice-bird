@testable import Invoice_Bird
import SwiftData
import Testing

@MainActor
struct StoreLaunchTests {
    struct DiskFull: Error {}

    @Test func `a store that opens is ready`() {
        let launch = StoreLaunch { try AppModelContainer.inMemory() }
        guard case .ready = launch else {
            Issue.record("Expected the store to be ready, got \(launch)")
            return
        }
    }

    @Test func `a store that can't open becomes an error to show, not a crash`() {
        let launch = StoreLaunch { throw DiskFull() }
        guard case let .failed(reason) = launch else {
            Issue.record("Expected a failure, got \(launch)")
            return
        }
        #expect(reason.contains("DiskFull"))
    }
}
