@testable import Invoice_Bird
import Testing

struct EmailLineBreaksTests {
    @Test func `lets an email break after the at sign and each dot`() {
        #expect("eve@bellamyhouse.example".withEmailLineBreaks == "eve@\u{200B}bellamyhouse.\u{200B}example")
    }

    @Test func `reads the same once the break points are removed`() {
        let email = "accounts@lantern.room.example"
        #expect(email.withEmailLineBreaks.replacing("\u{200B}", with: "") == email)
    }

    @Test func `leaves text without an at sign or dot as it is`() {
        #expect("nobody".withEmailLineBreaks == "nobody")
    }
}
