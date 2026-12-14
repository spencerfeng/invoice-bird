@testable import Invoice_Bird
import Testing

@MainActor
struct FreeLimitTests {
    @Test func `until Premium exists, a new invoice is always allowed`() throws {
        let store = try emptyStore()
        #expect(FreeLimit.allowsNewInvoice(in: store.mainContext))
    }
}
