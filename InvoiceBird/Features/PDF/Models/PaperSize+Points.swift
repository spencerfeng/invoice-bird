import CoreGraphics

extension PaperSize {
    /// The page in PDF points: A4 is 210 × 297 mm, Letter 8.5 × 11 in.
    var points: CGSize {
        switch self {
        case .a4: CGSize(width: 595.28, height: 841.89)
        case .letter: CGSize(width: 612, height: 792)
        }
    }

    /// "A4" or "Letter", as the preview's caption shows it.
    var title: String {
        switch self {
        case .a4: String(localized: "A4")
        case .letter: String(localized: "Letter")
        }
    }
}
