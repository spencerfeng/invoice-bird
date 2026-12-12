import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

@MainActor
struct PreviewDataTests {
    @Test func `the preview store has an invoice in every status, like the boards`() throws {
        let today = day(2026, 12, 13)
        let store = try AppModelContainer.makePreview(today: today)
        let invoices = try store.mainContext.fetch(FetchDescriptor<Invoice>())

        let statuses = Set(invoices.map { $0.status(today: today, calendar: sydney) })
        #expect(statuses == [.draft, .sent, .overdue, .paid, .void])

        let northwind = try #require(invoices.first { $0.number == "INV-0042" })
        #expect(northwind.client?.name == "Northwind Studio")
        #expect(try northwind.totals().total.amount == 2580)

        let profile = try #require(try store.mainContext.fetch(FetchDescriptor<BusinessProfile>()).first)
        #expect(profile.defaultTaxRate?.name == "GST")
    }
}
