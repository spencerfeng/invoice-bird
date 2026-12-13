@testable import InvoiceKit
import Testing

struct ClientInitialsTests {
    @Test(arguments: [
        ("Bright Path Co.", "BP"),
        ("Harbor & Pine", "HP"),
        ("okafor legal", "OL"),
        ("Lumen", "L"),
        ("  Émile  Zola ", "ÉZ"),
        ("3M Australia", "3A"),
        ("", ""),
        ("& Co", "C"),
    ])
    func `initials are the first letters of the first two words`(name: String, initials: String) {
        #expect(ClientInitials.of(name) == initials)
    }
}
