import Foundation
@testable import Invoice_Bird
import Testing

struct WebsiteTests {
    /// The pages App Store Connect also lists, with the trailing slash so the site needn't redirect first.
    @Test func `the website's Support and Privacy pages, as Settings opens them`() {
        #expect(Website.support.absoluteString == "https://invoicebird.spencerfeng.com/support/")
        #expect(Website.privacy.absoluteString == "https://invoicebird.spencerfeng.com/privacy/")
    }

    /// Premium is a one-time purchase under the App Store's standard licence; there is no Terms page of our own.
    @Test func `the Premium screen's Terms of Use are Apple's standard licence`() {
        #expect(
            Website.termsOfUse.absoluteString
                == "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/"
        )
    }
}
