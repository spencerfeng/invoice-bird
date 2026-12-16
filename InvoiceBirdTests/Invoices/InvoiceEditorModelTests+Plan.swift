import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

/// The editor and the plan: Premium templates, and counting new invoices for the free plan.
extension InvoiceEditorModelTests {
    @Test func `on Premium any template can be picked, with no Premium badge`() throws {
        let store = try emptyStore()
        let editor = newEditor(in: store)
        editor.premiumOverride = true
        #expect(editor.showsPremiumBadge(on: .modern) == false)

        editor.pick(.modern)
        #expect(editor.template == .modern)
        #expect(editor.premiumTemplateNote == nil)

        editor.premiumOverride = false
        #expect(editor.showsPremiumBadge(on: .modern))
        #expect(editor.showsPremiumBadge(on: .classic) == false)
    }

    @Test func `saving a new invoice or a duplicate counts it for the free plan; editing one doesn't`() throws {
        let store = try emptyStore()
        let counter = FreeInvoiceCounter(stores: [MemoryCountStore()], calendar: sydney)
        let editor = newEditor(in: store)
        editor.counter = counter
        editor.client = client(in: store)
        editor.lines = [line()]
        let made = try editor.save(now: day(2026, 12, 7))

        let duplicate = InvoiceEditorModel(
            context: store.mainContext,
            settings: settings(in: store),
            duplicating: made,
            today: day(2026, 12, 8),
            calendar: sydney,
        )
        duplicate.counter = counter
        let copy = try duplicate.save(now: day(2026, 12, 8))

        let edit = InvoiceEditorModel(
            context: store.mainContext,
            settings: settings(in: store),
            invoice: made,
            calendar: sydney,
        )
        edit.counter = counter
        edit.notes = "Changed"
        _ = try edit.save(now: day(2026, 12, 9))

        store.mainContext.delete(made)
        store.mainContext.delete(copy)
        #expect(counter.used(in: store.mainContext, today: day(2026, 12, 9)) == 2, "both still count once deleted")
        #expect(counter.count.ids == [made.id, copy.id])
    }
}
