@testable import Invoice_Bird
import Testing

struct PaperSizeTests {
    @Test(arguments: [
        ("US", PaperSize.letter), ("us", .letter), ("CA", .letter),
        ("AU", .a4), ("GB", .a4), ("NZ", .a4), ("", .a4),
    ])
    func `paper size starts as Letter in the US and Canada, A4 elsewhere`(country: String, expected: PaperSize) {
        #expect(PaperSize.default(forCountry: country) == expected)
    }
}
