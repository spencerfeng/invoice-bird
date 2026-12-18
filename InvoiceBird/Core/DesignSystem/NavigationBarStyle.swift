import UIKit

/// The system bar's large title in SF Pro Rounded, as the boards' headings are, and its Back button black like every
/// bar button (``barButtonColour()``). SwiftUI can set neither, so they're set once at launch through UIKit's
/// appearance, which the bars SwiftUI draws follow. The title still follows the text size (checked on a device).
///
/// The font goes on the bar's appearance objects as well as the bar: coming back from a pushed screen, the bar is
/// restyled from those objects, and with the font only on the bar the title turned back into plain SF Pro (found on
/// a device, 2026-12-18). Each starts from the system's own default, so the glass and scroll edge stay as they are.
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
