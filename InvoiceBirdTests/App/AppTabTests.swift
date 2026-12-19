@testable import Invoice_Bird
import Testing

struct AppTabTests {
    @Test func `the tab bar is Home, Invoices, Clients, Settings`() {
        #expect(AppTab.allCases.map { String(localized: $0.title) } == ["Home", "Invoices", "Clients", "Settings"])
    }
}
