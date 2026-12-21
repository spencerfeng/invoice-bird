import SwiftData
import SwiftUI

/// Pushes Your Business on the current tab's stack from deeper in it, such as an invoice's address hint.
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
