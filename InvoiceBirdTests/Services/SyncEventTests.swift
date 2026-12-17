import CloudKit
import Foundation
@testable import Invoice_Bird
import Testing

struct SyncEventTests {
    @Test func `iCloud is full when CloudKit says so, alone or for any record in a batch`() {
        #expect(SyncEvent.isICloudFull(CKError(.quotaExceeded)))

        let batch = CKError(.partialFailure, userInfo: [
            CKPartialErrorsByItemIDKey: [
                CKRecord.ID(recordName: "a"): CKError(.serverRecordChanged),
                CKRecord.ID(recordName: "b"): CKError(.quotaExceeded),
            ]
        ])
        #expect(SyncEvent.isICloudFull(batch))
    }

    @Test func `other failures aren't a full iCloud`() {
        #expect(SyncEvent.isICloudFull(CKError(.notAuthenticated)) == false)
        #expect(SyncEvent.isICloudFull(CKError(.partialFailure)) == false)
        #expect(SyncEvent.isICloudFull(CocoaError(.fileWriteOutOfSpace)) == false)
        #expect(SyncEvent.isICloudFull(nil) == false)
    }

    @Test func `the status reads as on the boards, with when it last synced`() {
        let now = day(2026, 12, 17)
        let english = Locale(identifier: "en_AU")
        #expect(SyncStatus.synced(now.addingTimeInterval(-20)).line(now: now, locale: english) == "Synced just now")
        #expect(SyncStatus.synced(now.addingTimeInterval(-300)).line(now: now, locale: english) ==
            "Synced 5 minutes ago")
        #expect(SyncStatus.uploading.line(now: now) == "Uploading your invoices and clients…")
        #expect(SyncStatus.full.line(now: now) == "iCloud is full · Saved on this iPhone")
        #expect(SyncStatus.notSignedIn.line(now: now) == "Not signed in to iCloud · Saved on this iPhone")
        #expect(SyncStatus.off.line(now: now) == "Off · Saved on this iPhone")
    }

    @Test func `on You're Premium the line starts with On while syncing, not before a reason it isn't`() {
        let now = day(2026, 12, 17)
        #expect(SyncStatus.uploading.line(now: now, saysOn: true) == "On · Uploading your invoices and clients…")
        #expect(SyncStatus.full.line(now: now, saysOn: true) == "iCloud is full · Saved on this iPhone")
    }
}
