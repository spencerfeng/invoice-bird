import CoreData
import Foundation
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

    @Test(arguments: [
        (NSPersistentCloudKitContainer.EventType.setup, SyncEventLog.Kind.setup),
        (.export, .export),
        (.import, .import),
    ])
    func `each Core Data sync event type has a kind`(
        type: NSPersistentCloudKitContainer.EventType,
        kind: SyncEventLog.Kind,
    ) {
        #expect(SyncEventLog.Kind(type) == kind)
    }

    @Test func `a notification without a sync event gives no line`() {
        let empty = Notification(name: NSPersistentCloudKitContainer.eventChangedNotification)
        let unrelated = Notification(
            name: NSPersistentCloudKitContainer.eventChangedNotification,
            userInfo: [NSPersistentCloudKitContainer.eventNotificationUserInfoKey: "not an event"],
        )
        #expect(SyncEventLog.line(for: empty) == nil)
        #expect(SyncEventLog.line(for: unrelated) == nil)
    }
}
