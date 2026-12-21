import Foundation
@testable import Invoice_Bird
import Testing

struct WebsiteTests {
    /// The pages App Store Connect also lists, with the trailing slash so the site needn't redirect first.
    @Test func `the website's Support and Privacy pages, as Settings opens them`() {
        #expect(Website.support.absoluteString == "https://invoicebird.spencerfeng.com/support/")
        #expect(Website.privacy.absoluteString == "https://invoicebird.spencerfeng.com/privacy/")
    }
}
