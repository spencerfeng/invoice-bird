@testable import InvoiceKit
import Testing

struct ItemSearchTests {
    private let items = [
        ItemLabel(name: "Logo design", description: "For a website"),
        ItemLabel(name: "New website", description: ""),
        ItemLabel(name: "1 year web hosting", description: "Domain included"),
        ItemLabel(name: "", description: "Web copy, per page"),
        ItemLabel(name: "Cobweb removal", description: ""),
        ItemLabel(name: "Café menu", description: "Print ready"),
    ]

    private func search(_ query: String) -> [String] {
        ItemSearch.filter(items, query: query) { $0 }.map(\.title)
    }

    private func suggest(_ typed: String, limit: Int = 4) -> [String] {
        ItemSearch.suggestions(items, typed: typed, limit: limit) { $0 }.map(\.title)
    }

    @Test func `search looks in names and descriptions, whatever the case, accents and spaces around it`() {
        #expect(search("DOMAIN") == ["1 year web hosting"])
        #expect(search(" cafe ") == ["Café menu"])
        #expect(search("per page") == ["Web copy, per page"])
        #expect(search("plumbing").isEmpty)
    }

    @Test(arguments: ["", "  "])
    func `with nothing typed, search shows everything and there are no suggestions`(query: String) {
        #expect(search(query).count == items.count)
        #expect(suggest(query).isEmpty)
    }

    @Test func `search keeps the list's order`() {
        #expect(search("web") == [
            "Logo design", "New website", "1 year web hosting", "Web copy, per page", "Cobweb removal",
        ])
    }

    @Test func `suggestions put a title that starts with it first, then a word that does, then the rest`() {
        #expect(suggest("web", limit: 9) == [
            "Web copy, per page", "New website", "1 year web hosting", "Cobweb removal", "Logo design",
        ])
        #expect(suggest("web hosting") == ["1 year web hosting"], "words after the first, typed on")
    }

    @Test func `suggestions stop at the limit`() {
        #expect(suggest("web") == ["Web copy, per page", "New website", "1 year web hosting", "Cobweb removal"])
    }
}
