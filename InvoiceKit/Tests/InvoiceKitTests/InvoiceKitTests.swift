import InvoiceKit
import Testing

struct InvoiceKitTests {
    @Test func `package is importable`() {
        #expect(!InvoiceKit.version.isEmpty)
    }
}
