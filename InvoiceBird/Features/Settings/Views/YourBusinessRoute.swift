import SwiftData
import SwiftUI

/// Pushes Your business from a screen deeper in a tab, such as an invoice's "Add address", on that tab's own stack.
struct YourBusinessRoute: Hashable {}

extension View {
    /// Declares where ``YourBusinessRoute`` goes, at the root of a tab's navigation stack.
    func yourBusinessDestination(_ business: BusinessProfile?, context: ModelContext) -> some View {
        navigationDestination(for: YourBusinessRoute.self) { _ in
            if let business {
                BusinessProfileView(settings: business, context: context)
            }
        }
    }
}
