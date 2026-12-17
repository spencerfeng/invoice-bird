import Foundation
@testable import Invoice_Bird
import Testing

/// iCloud sync wired to Premium (DESIGN.md, iCloud sync): on with Premium, the switch and a signed-in account;
/// what Settings and You're Premium say about it.
@MainActor
struct ICloudSyncTests {
    private let defaults: UserDefaults
    private let account = FakeICloudAccount()

    init() throws {
        let suite = "ICloudSyncTests-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
    }

    private func sync(premium: Bool = true) -> ICloudSync {
        ICloudSync(defaults: defaults, account: account) { premium }
    }

    @Test func `syncs only with Premium, the switch on and a signed-in iCloud account`() async {
        account.status = .available
        let premium = sync()
        await premium.checkAccount()
        #expect(premium.shouldSync)

        premium.isOn = false
        #expect(premium.shouldSync == false)

        let free = sync(premium: false)
        await free.checkAccount()
        #expect(free.shouldSync == false)

        account.status = .noAccount
        let signedOut = sync()
        await signedOut.checkAccount()
        #expect(signedOut.shouldSync == false)
    }

    @Test func `iCloud that can't be reached for a moment keeps the store syncing; restricted iCloud doesn't`() async {
        account.status = .unavailable
        let sync = sync()
        await sync.checkAccount()
        #expect(sync.shouldSync, "sync retries by itself; reopening would close open screens for nothing")

        account.status = .restricted
        await sync.checkAccount()
        #expect(sync.shouldSync == false)
    }

    @Test func `the switch starts on and is remembered for the next launch`() {
        let first = sync()
        #expect(first.isOn)
        first.isOn = false
        #expect(sync().isOn == false)
    }

    @Test func `signing in or out of iCloud while the app runs is followed`() async {
        account.status = .available
        let sync = sync()
        let following = Task { await sync.followAccount() }
        defer { following.cancel() }
        await waitUntil { sync.shouldSync }

        account.change(to: .noAccount)
        await waitUntil { !sync.shouldSync }
        #expect(sync.accountStatus == .noAccount)
    }

    @Test func `the status follows sync's uploads, and the last sync is remembered for the next launch`() async {
        let sync = sync()
        await sync.checkAccount()
        #expect(sync.status == .waiting)

        let firstUpload = UUID()
        sync.record(SyncEvent(id: firstUpload, kind: .export, endDate: nil, succeeded: false))
        #expect(sync.status == .uploading, "nothing synced yet: the first upload")

        let done = day(2026, 12, 17)
        sync.record(SyncEvent(id: firstUpload, kind: .export, endDate: done, succeeded: true))
        #expect(sync.status == .synced(done))

        sync.record(SyncEvent(id: UUID(), kind: .import, endDate: nil, succeeded: false))
        #expect(sync.status == .syncing)

        let nextLaunch = self.sync()
        await nextLaunch.checkAccount()
        #expect(nextLaunch.status == .synced(done))
    }

    @Test func `an upload the old store never finished doesn't keep it saying Syncing after a reopen`() async {
        let sync = sync()
        await sync.checkAccount()
        sync.record(SyncEvent(id: UUID(), kind: .export, endDate: day(2026, 12, 17), succeeded: true))
        sync.record(SyncEvent(id: UUID(), kind: .export, endDate: nil, succeeded: false))
        #expect(sync.status == .syncing)

        sync.storeReopened(syncing: true)
        #expect(sync.status == .synced(day(2026, 12, 17)))
    }

    @Test func `while the open store isn't syncing, it never says it synced`() async {
        let sync = sync()
        await sync.checkAccount()
        sync.record(SyncEvent(id: UUID(), kind: .export, endDate: day(2026, 12, 17), succeeded: true))

        sync.storeReopened(syncing: false)
        #expect(sync.status == .waiting, "the store with sync didn't open, or You're Premium is still showing")

        sync.storeReopened(syncing: true)
        #expect(sync.status == .synced(day(2026, 12, 17)))
    }

    @Test func `a full iCloud, the switch off or no iCloud account each say why it isn't syncing`() async {
        let sync = sync()
        await sync.checkAccount()
        sync.record(SyncEvent(
            id: UUID(),
            kind: .export,
            endDate: day(2026, 12, 17),
            succeeded: false,
            iCloudFull: true,
        ))
        #expect(sync.status == .full)
        sync.record(SyncEvent(id: UUID(), kind: .export, endDate: day(2026, 12, 18), succeeded: true))
        #expect(sync.status == .synced(day(2026, 12, 18)), "room again")

        sync.record(SyncEvent(id: UUID(), kind: .export, endDate: day(2026, 12, 19), succeeded: false))
        #expect(sync.status == .failed)

        sync.isOn = false
        #expect(sync.status == .off)

        sync.isOn = true
        account.status = .noAccount
        await sync.checkAccount()
        #expect(sync.status == .notSignedIn)
        account.status = .restricted
        await sync.checkAccount()
        #expect(sync.status == .unavailable)
    }

    @Test func `the store has caught up once its first download finishes, and each download is counted`() {
        let sync = sync()
        sync.storeReopened(syncing: true)
        #expect(sync.hasCaughtUp == false)

        sync.record(SyncEvent(id: UUID(), kind: .setup, endDate: day(2026, 12, 17), succeeded: true))
        sync.record(SyncEvent(id: UUID(), kind: .export, endDate: day(2026, 12, 17), succeeded: true))
        #expect(sync.hasCaughtUp == false, "only a download brings what's in iCloud")

        sync.record(SyncEvent(id: UUID(), kind: .import, endDate: day(2026, 12, 17), succeeded: true))
        #expect(sync.hasCaughtUp)
        #expect(sync.downloads == 1)

        sync.storeReopened(syncing: true)
        #expect(sync.hasCaughtUp == false, "a newly opened store starts again")
    }

    @Test func `a store that can't set up or download is in trouble, not caught up, until a download succeeds`() {
        let sync = sync()
        sync.storeReopened(syncing: true)
        sync.record(SyncEvent(id: UUID(), kind: .setup, endDate: day(2026, 12, 17), succeeded: false))
        #expect(sync.hasSyncTrouble, "sync retries by itself; the user may set up while waiting")
        #expect(sync.hasCaughtUp == false)

        sync.storeReopened(syncing: true)
        #expect(sync.hasSyncTrouble == false, "a newly opened store starts again")
        sync.record(SyncEvent(id: UUID(), kind: .import, endDate: day(2026, 12, 17), succeeded: false))
        #expect(sync.hasSyncTrouble)
        #expect(sync.downloads == 0)

        sync.record(SyncEvent(id: UUID(), kind: .import, endDate: day(2026, 12, 18), succeeded: true))
        #expect(sync.hasCaughtUp)
        #expect(sync.hasSyncTrouble == false)
    }
}
