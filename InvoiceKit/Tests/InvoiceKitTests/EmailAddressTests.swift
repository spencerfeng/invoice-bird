@testable import InvoiceKit
import Testing

struct EmailAddressTests {
    @Test(arguments: ["you@business.com", "billing@northwind.example", " a@b.co ", "first.last+tag@sub.domain.com.au"])
    func `addresses that look like email are accepted`(text: String) {
        #expect(EmailAddress.looksValid(text))
    }

    @Test(arguments: [
        "spencer@",
        "spencer",
        "@business.com",
        "a@b",
        "a b@c.com",
        "a@b c.com",
        "a@@b.com",
        "a@b.",
        "a@.com"
    ])
    func `anything else doesn't look like an email address`(text: String) {
        #expect(!EmailAddress.looksValid(text))
    }
}
