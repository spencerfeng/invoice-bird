@testable import Invoice_Bird
import Testing

struct SyncEventLogTests {
    @Test(arguments: [
        (SyncEventLog.Kind.setup, "iCloud sync: setup succeeded"),
        (.export, "iCloud sync: export succeeded"),
        (.import, "iCloud sync: import succeeded"),
    ])
    func `a finished event says what succeeded`(kind: SyncEventLog.Kind, expected: String) {
        #expect(SyncEventLog.message(kind: kind, finished: true, succeeded: true, error: nil) == expected)
    }

    @Test func `a failed event says why`() {
        let message = SyncEventLog.message(
            kind: .export,
            finished: true,
            succeeded: false,
            error: "Not signed in to iCloud",
        )
        #expect(message == "iCloud sync: export failed: Not signed in to iCloud")
    }

    @Test func `an event still in progress isn't logged`() {
        #expect(SyncEventLog.message(kind: .import, finished: false, succeeded: false, error: nil) == nil)
    }
}
