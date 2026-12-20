@testable import Invoice_Bird
import SwiftUI
import Testing

/// When the invoice's screen splits into two columns: the PDF beside the rest, on the iPhone Duo's inner screen with
/// the list hidden (board InvoiceWide).
struct InvoiceDetailLayoutTests {
    @Test func `the Duo's inner screen with the list hidden shows the PDF beside the rest`() {
        // 951 pt less the system's tab column.
        #expect(InvoiceDetailLayout(width: 801, sizeClass: .regular, typeSize: .large) == .twoColumns)
    }

    @Test func `beside the list the detail is too narrow, so it keeps one column`() {
        // 951 pt less the 340 pt list column.
        #expect(InvoiceDetailLayout(width: 611, sizeClass: .regular, typeSize: .large) == .oneColumn)
    }

    @Test func `two columns start where both fit: the summary's 340, the gap, the larger page in its card, the sides`() {
        // 340 + 28 + (300 + 2 × 18) + 40.
        #expect(InvoiceDetailLayout(width: 743, sizeClass: .regular, typeSize: .large) == .oneColumn)
        #expect(InvoiceDetailLayout(width: 744, sizeClass: .regular, typeSize: .large) == .twoColumns)
    }

    @Test(arguments: [UserInterfaceSizeClass.compact, nil])
    func `the iPhone and the Duo folded keep one column, however wide`(sizeClass: UserInterfaceSizeClass?) {
        #expect(InvoiceDetailLayout(width: 1000, sizeClass: sizeClass, typeSize: .large) == .oneColumn)
    }

    @Test func `at accessibility text sizes the text keeps the width, in one column`() {
        #expect(InvoiceDetailLayout(width: 801, sizeClass: .regular, typeSize: .accessibility2) == .oneColumn)
        #expect(InvoiceDetailLayout(width: 801, sizeClass: .regular, typeSize: .xxxLarge) == .twoColumns)
    }
}
