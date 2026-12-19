import Foundation

/// The tab bar, in order.
enum AppTab: Hashable, CaseIterable {
    case home
    case invoices
    case clients
    case settings

    /// Localizable, so the catalog picks the titles up.
    var title: LocalizedStringResource {
        switch self {
        case .home: "Home"
        case .invoices: "Invoices"
        case .clients: "Clients"
        case .settings: "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "house"
        case .invoices: "doc.text"
        case .clients: "person"
        case .settings: "gearshape"
        }
    }
}
