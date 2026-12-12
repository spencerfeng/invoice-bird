@testable import InvoiceKit
import Testing

struct InvoiceNumberingTests {
    @Test func `the first invoice gets the number set in setup`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: "INV-", nextNumber: "0001"))
        #expect(numbering.numberForNewInvoice(existing: []) == "INV-0001")
    }

    @Test func `numbering continues from the highest number used`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: "INV-", nextNumber: "0005"))
        let existing = ["INV-0001", "INV-0042", "INV-0003"]
        #expect(numbering.numberForNewInvoice(existing: existing) == "INV-0043")
    }

    @Test func `other prefixes and non-digit numbers don't move the count`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: "INV-", nextNumber: "0005"))
        let existing = ["2027-0100", "INV-0042a", "INV-+50", "INV-", "INV- 77"]
        #expect(numbering.numberForNewInvoice(existing: existing) == "INV-0005")
    }

    @Test func `a deleted invoice's number is never handed out again`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: "INV-", nextNumber: "0042"))
        let created = numbering.numberForNewInvoice(existing: [])
        let afterCreating = numbering.advanced(past: created)
        // INV-0042 is then deleted, so no invoices exist.
        #expect(afterCreating.numberForNewInvoice(existing: []) == "INV-0043")
    }

    @Test func `the number grows past the typed width`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: "INV-", nextNumber: "9999"))
        let afterCreating = numbering.advanced(past: "INV-9999")
        #expect(afterCreating.numberForNewInvoice(existing: ["INV-9999"]) == "INV-10000")
    }

    @Test func `a blank prefix numbers with digits only`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: "", nextNumber: "1"))
        #expect(numbering.numberForNewInvoice(existing: ["7", "INV-0100"]) == "8")
    }

    @Test(arguments: ["", "00a1", "-1", "+1", " 12", "1.0", "１２", "1234567890123456789"])
    func `the next number must be digits only`(typed: String) {
        #expect(InvoiceNumbering(prefix: "INV-", nextNumber: typed) == nil)
    }

    @Test func `absurdly long hand-typed numbers are ignored, not a crash`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: "INV-", nextNumber: "0005"))
        #expect(numbering.numberForNewInvoice(existing: ["INV-9223372036854775807"]) == "INV-0005")
        #expect(numbering.advanced(past: "INV-9223372036854775807") == numbering)
    }

    @Test(arguments: [
        ("INV-0042", true),
        (" inv-0042 ", true),
        ("INV-0043", false),
        ("INV-042", false),
    ])
    func `a number already used by another invoice is a duplicate`(typed: String, isDuplicate: Bool) {
        let others = ["INV-0041", "INV-0042"]
        #expect(InvoiceNumbering.isDuplicate(typed, among: others) == isDuplicate)
    }

    @Test func `numbering never hands out a number the duplicate check would flag`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: "INV-", nextNumber: "0042"))
        let existing = [" inv-0042 "]
        let next = numbering.numberForNewInvoice(existing: existing)
        #expect(next == "INV-0043")
        #expect(!InvoiceNumbering.isDuplicate(next, among: existing))
    }

    @Test func `a prefix typed with a leading space still sees hand-typed numbers`() throws {
        let numbering = try #require(InvoiceNumbering(prefix: " INV-", nextNumber: "0001"))
        let existing = [" INV-0042"]
        let next = numbering.numberForNewInvoice(existing: existing)
        #expect(InvoiceNumbering.isDuplicate(next, among: existing) == false)
        #expect(next.hasSuffix("0043"))
    }
}
