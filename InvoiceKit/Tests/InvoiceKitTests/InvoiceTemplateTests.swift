@testable import InvoiceKit
import Testing

struct InvoiceTemplateTests {
    @Test func `six templates, Classic free and the rest Premium`() {
        #expect(InvoiceTemplate.allCases.map(\.name) == ["Classic", "Modern", "Minimal", "Bold", "Elegant", "Compact"])
        #expect(InvoiceTemplate.allCases.filter(\.isPremium).count == 5)
        #expect(InvoiceTemplate.classic.isPremium == false)
    }

    @Test func `a template is stored by its id, and an unknown id falls back to Classic`() {
        #expect(InvoiceTemplate(id: "modern") == .modern)
        #expect(InvoiceTemplate.modern.id == "modern")
        #expect(InvoiceTemplate(id: "nonsense") == .classic)
    }
}
