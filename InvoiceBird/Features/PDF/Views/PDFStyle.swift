import InvoiceKit
import SwiftUI

/// The PDF's type and colours (board PDF), fixed in points: paper doesn't follow Dynamic Type or dark mode.
enum PDFStyle {
    static let ink = Color(red: 0x14 / 255, green: 0x17 / 255, blue: 0x1F / 255)
    static let grey = Color(red: 0x5B / 255, green: 0x63 / 255, blue: 0x72 / 255)
    static let softText = Color(red: 0x3A / 255, green: 0x41 / 255, blue: 0x50 / 255)
    static let rule = Color(red: 0xE3 / 255, green: 0xE6 / 255, blue: 0xEC / 255)
    static let margin: CGFloat = 48
    static let body: CGFloat = 10

    /// The gaps between a page's blocks, shared by the page and the layout that measures it.
    enum Gap {
        /// Above Bill to, under the header.
        static let parties: CGFloat = 36
        /// Above the lines on the first page (later pages start at the margin).
        static let firstLines: CGFloat = 32
        /// Above the totals.
        static let totals: CGFloat = 14
        /// Above the page number.
        static let pageNumber: CGFloat = 14
    }

    static func font(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }
}

extension AccentColor {
    var color: Color {
        Color(red: Double(red) / 255, green: Double(green) / 255, blue: Double(blue) / 255)
    }
}

/// A small grey capital label ("BILL TO", "ISSUED").
struct PDFLabel: View {
    let text: String

    var body: some View {
        Text(verbatim: text.uppercased())
            .font(PDFStyle.font(8, .semibold))
            .tracking(0.64)
            .foregroundStyle(PDFStyle.grey)
    }
}
