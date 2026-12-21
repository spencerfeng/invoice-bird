import SwiftUI
import UIKit

extension View {
    /// Moves `today` on when the app returns or the day changes, so Overdue, "edited today" and the chart's month stay
    /// current.
    func keepsCurrentDay(_ today: Binding<Date>) -> some View {
        modifier(CurrentDay(today: today))
    }
}

private struct CurrentDay: ViewModifier {
    @Binding var today: Date
    @Environment(\.scenePhase) private var scenePhase
    private let dayChanges = NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    today = .now
                }
            }
            .onReceive(dayChanges) { _ in
                today = .now
            }
    }
}
