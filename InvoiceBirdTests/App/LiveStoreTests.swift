import Foundation
@testable import Invoice_Bird
import SwiftData
import Testing

/// The open store, reopened with or without iCloud sync while the app runs (DESIGN.md, iCloud sync: same store,
/// switching never moves or loses data).
@MainActor
struct LiveStoreTests {
    /// Every store the app opened, and whether it synced. Each is in memory here.
    @MainActor
    private final class Opener {
        var opened: [Bool] = []
        var failsWithSync = false

        func open(sync: Bool) throws -> ModelContainer {
            if sync, failsWithSync {
                throw CocoaError(.fileReadUnknown)
            }
            opened.append(sync)
            return try AppModelContainer.inMemory()
        }
    }

    @Test func `the store is reopened only when whether it syncs changes`() {
        let opener = Opener()
        let store = LiveStore(sync: false) { try opener.open(sync: $0) }
        let first = store.container
        #expect(first != nil)

        store.setSyncing(false)
        #expect(store.container === first, "already local: left alone")

        store.setSyncing(true)
        #expect(store.isSyncing)
        #expect(store.container !== first)
        #expect(opener.opened == [false, true])
    }

    @Test func `while the Premium sheet is open the store waits, and reopens once it closes`() {
        let opener = Opener()
        let store = LiveStore(sync: false) { try opener.open(sync: $0) }
        let first = store.container

        store.hold()
        store.setSyncing(true)
        #expect(store.container === first, "You're Premium is still showing")
        #expect(store.isSyncing == false)

        store.release()
        #expect(store.isSyncing)
        #expect(store.container !== first)
    }

    @Test func `if it can't reopen with sync, the store on this iPhone stays open`() {
        let opener = Opener()
        opener.failsWithSync = true
        let store = LiveStore(sync: false) { try opener.open(sync: $0) }
        let first = store.container

        store.setSyncing(true)
        #expect(store.container === first)
        #expect(store.isSyncing == false)
    }

    @Test func `if it can't open with sync at launch, it opens on this iPhone only`() {
        let opener = Opener()
        opener.failsWithSync = true
        var reported: [Bool] = []
        let store = LiveStore(
            sync: true,
            opened: { reported.append($0) },
            open: { try opener.open(sync: $0) },
        )
        #expect(store.container != nil)
        #expect(store.isSyncing == false)
        #expect(reported == [false], "the store that opened is the one reported")
    }

    @Test func `the screens keep the old store until the new one is open, so nothing flashes`() {
        let opener = Opener()
        var store: LiveStore?
        var hadStore: [Bool] = []
        store = LiveStore(sync: false) { sync in
            hadStore.append(store?.container != nil)
            return try opener.open(sync: sync)
        }
        store?.setSyncing(true)
        #expect(hadStore == [false, true], "at launch there's none yet; on a reopen the old one stays")
    }

    struct DiskFull: Error {}

    @Test func `a store that can't open at all becomes an error to show, not a crash`() {
        let store = LiveStore(sync: true) { _ in throw DiskFull() }
        #expect(store.container == nil)
        #expect(store.failure?.contains("DiskFull") == true)
    }

    @Test func `changes not yet saved are saved before the store is reopened`() throws {
        let opener = Opener()
        var store: LiveStore?
        var unsavedAtReopen: [Bool] = []
        store = LiveStore(sync: false) { sync in
            unsavedAtReopen.append(store?.container?.mainContext.hasChanges ?? false)
            return try opener.open(sync: sync)
        }
        let old = try #require(store?.container)
        old.mainContext.autosaveEnabled = false
        _ = sampleInvoice(in: old)

        store?.setSyncing(true)
        #expect(unsavedAtReopen == [false, false])
    }

    @Test func `tidying waits while a screen holds the store, and restarts the screens only if it changed something`() {
        let opener = Opener()
        let store = LiveStore(sync: true) { try opener.open(sync: $0) }
        var runs = 0

        store.hold()
        store.tidy { _ in
            runs += 1
            return true
        }
        #expect(runs == 0, "an editor is open")
        #expect(store.screenRestarts == 0)

        store.release()
        #expect(runs == 1)
        #expect(store.screenRestarts == 1, "something was removed: the screens restart")

        store.tidy { _ in false }
        #expect(store.screenRestarts == 1)
    }

    @Test func `each store that opens is reported at once, with whether it syncs`() {
        let opener = Opener()
        var reported: [Bool] = []
        let store = LiveStore(
            sync: false,
            opened: { reported.append($0) },
            open: { try opener.open(sync: $0) },
        )
        #expect(reported == [false], "before any screen or sync event, so none is missed")

        store.setSyncing(true)
        #expect(reported == [false, true])
    }

    @Test func `a store that should sync but can't says so, until sync opens or isn't wanted`() {
        let opener = Opener()
        opener.failsWithSync = true
        let store = LiveStore(sync: true) { try opener.open(sync: $0) }
        #expect(store.syncWontOpen, "opened on this iPhone only: nothing will come from iCloud")

        store.setSyncing(false)
        #expect(store.syncWontOpen == false)

        opener.failsWithSync = false
        store.setSyncing(true)
        #expect(store.isSyncing)
        #expect(store.syncWontOpen == false)
    }

    @Test func `a store that doesn't sync is never tidied: duplicates only come from another iPhone`() {
        let opener = Opener()
        let store = LiveStore(sync: false) { try opener.open(sync: $0) }
        var runs = 0
        store.tidy { _ in
            runs += 1
            return true
        }
        #expect(runs == 0)
        #expect(store.screenRestarts == 0)
    }
}
