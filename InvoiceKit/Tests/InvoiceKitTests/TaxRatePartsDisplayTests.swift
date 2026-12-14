@testable import InvoiceKit
import Testing

struct TaxRatePartsDisplayTests {
    @Test func `a one-part rate reads as its name and percent`() {
        #expect(gst10.displayName == "GST")
        #expect(gst10.summary == "GST 10%")
        #expect(gstFree.summary == "GST free 0%")
    }

    @Test func `a two-part rate reads as both names and the combined percent`() {
        let gstPlusPST = TaxRateParts(components: [
            TaxComponent(name: "GST", percent: dec("5")),
            TaxComponent(name: "PST", percent: dec("7")),
        ])
        #expect(gstPlusPST.displayName == "GST + PST")
        #expect(gstPlusPST.summary == "GST + PST 12%")
        #expect(quebec.summary == "GST + QST 14.975%")
    }

    @Test func `percents keep their decimals but no trailing zeros`() {
        #expect(TaxRateParts(name: "VAT", percent: dec("20.0")).summary == "VAT 20%")
        #expect(TaxRateParts(name: "Tax", percent: dec("8.25")).summary == "Tax 8.25%")
    }

    @Test func `a line names its rate with the percent, except a 0% rate goes by its name`() {
        #expect(gst10.lineLabel == "GST 10%")
        #expect(gstFree.lineLabel == "GST free")
        #expect(quebec.lineLabel == quebec.summary)
    }
}
