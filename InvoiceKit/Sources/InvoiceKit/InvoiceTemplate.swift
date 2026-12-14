/// The PDF's look (DESIGN.md, Templates): Classic is free; the other five come with Premium. Stored by `id` in
/// Settings and on an invoice that picks its own.
public enum InvoiceTemplate: String, CaseIterable, Hashable, Sendable, Identifiable {
    case classic, modern, minimal, bold, elegant, compact

    public var id: String {
        rawValue
    }

    /// A stored id; anything unknown (say, from a newer version of the app) reads as Classic.
    public init(id: String) {
        self = InvoiceTemplate(rawValue: id) ?? .classic
    }

    /// The name shown in menus. Template names are product names, kept as they are in every language.
    public var name: String {
        switch self {
        case .classic: "Classic"
        case .modern: "Modern"
        case .minimal: "Minimal"
        case .bold: "Bold"
        case .elegant: "Elegant"
        case .compact: "Compact"
        }
    }

    public var isPremium: Bool {
        self != .classic
    }
}
