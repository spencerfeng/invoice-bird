import UIKit

/// The bar's large title in SF Pro Rounded and a black Back button. SwiftUI can set neither, so UIKit's appearance sets
/// them at launch; the title still follows the text size.
///
/// The font goes on the appearance objects too: coming back from a pushed screen the bar is restyled from them, and
/// without it the title turned plain (found on a device, 2026-12-18). Each starts from the system default, so the glass
/// stays as it is.
enum NavigationBarStyle {
    @MainActor
    static func apply() {
        let bold = UIFont.systemFont(ofSize: 34, weight: .bold)
        let rounded = bold.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: 0) } ?? bold
        let largeTitle: [NSAttributedString.Key: Any] = [
            .font: UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: rounded)
        ]
        let bar = UINavigationBar.appearance()
        bar.tintColor = .label
        bar.largeTitleTextAttributes = largeTitle
        bar.standardAppearance = withLargeTitle(largeTitle, from: bar.standardAppearance)
        bar.scrollEdgeAppearance = withLargeTitle(largeTitle, from: bar.scrollEdgeAppearance)
        bar.compactAppearance = withLargeTitle(largeTitle, from: bar.compactAppearance)
    }

    @MainActor
    private static func withLargeTitle(
        _ attributes: [NSAttributedString.Key: Any],
        from current: UINavigationBarAppearance?,
    ) -> UINavigationBarAppearance {
        let appearance = current?.copy() ?? UINavigationBarAppearance()
        appearance.largeTitleTextAttributes = attributes
        return appearance
    }
}
