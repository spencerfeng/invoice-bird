@testable import InvoiceKit
import Testing

struct ItemLabelTests {
    @Test func `a named item is titled by its name, with the description under it`() {
        let label = ItemLabel(name: " Logo design ", description: "Two concepts,\nthree rounds")
        #expect(label.hasName)
        #expect(label.title == "Logo design")
        #expect(label.detail == "Two concepts,\nthree rounds")
    }

    @Test(arguments: ["", "  \n"])
    func `a name on its own has nothing under it`(description: String) {
        let label = ItemLabel(name: "Logo design", description: description)
        #expect(label.title == "Logo design")
        #expect(label.detail == nil)
    }

    @Test(arguments: ["", "  \n"])
    func `without a name the description is the title, exactly as typed`(name: String) {
        let label = ItemLabel(name: name, description: "Website design, per page ")
        #expect(!label.hasName)
        #expect(label.title == "Website design, per page ")
        #expect(label.detail == nil)
    }

    @Test func `the key ignores case and the spaces around the title`() {
        #expect(ItemLabel(name: " Logo Design\n", description: "Two concepts").key == "logo design")
        #expect(ItemLabel(name: " ", description: " Logo design ").key == "logo design")
        #expect(ItemLabel(name: "", description: " \n").key.isEmpty)
    }
}
