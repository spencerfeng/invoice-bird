import Foundation
@testable import Invoice_Bird
import Testing

/// The note over the Premium screen when New invoice or Duplicate is past the free plan's cap (board
/// PremiumLimit).
struct PremiumLimitNoteTests {
    private let australia = Locale(identifier: "en_AU")

    @Test func `it names this month and the day the free invoices come back`() {
        let note = PremiumLimitNote(today: day(2026, 12, 17), calendar: sydney, locale: australia)
        #expect(note.title == "You've used your 2 free invoices for December.")
        #expect(note
            .detail ==
            "Your free invoices reset on 1 January. Your drafts, sent invoices and clients are all still here.")
    }

    @Test func `in the middle of the year it reads the same way`() {
        let note = PremiumLimitNote(today: day(2027, 6, 30), calendar: sydney, locale: australia)
        #expect(note.title == "You've used your 2 free invoices for June.")
        #expect(note.detail.hasPrefix("Your free invoices reset on 1 July."))
    }
}
