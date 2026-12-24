import SwiftUI
import Testing
import UIKit

/// A view on screen in a window, at the top, where its text fields are real; an image renderer draws only
/// placeholders (see ``DrawnView``).
@MainActor
final class HostedView {
    struct TimedOut: Error {}

    let window: UIWindow
    /// The width the view takes when offered the window's.
    var fittingWidth: CGFloat {
        host.sizeThatFits(in: window.bounds.size).width
    }

    private let host: UIHostingController<AnyView>

    init(_ view: some View, width: CGFloat, size: DynamicTypeSize = .large) throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let content = view.frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea()
            .environment(\.dynamicTypeSize, size)
        host = UIHostingController(rootView: AnyView(content))
        window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.frame = CGRect(x: 0, y: 0, width: width, height: 900)
        window.makeKeyAndVisible()
    }

    /// The text fields in order, once there are `count` of them.
    func textFields(_ count: Int) async throws -> [UITextField] {
        var fields: [UITextField] = []
        try await wait {
            fields = Self.textFields(in: window)
            return fields.count == count
        }
        return fields
    }

    /// Where a view inside is, in the window.
    func frame(of view: UIView) -> CGRect {
        view.convert(view.bounds, to: window)
    }

    /// Lays out until `isDone`, for up to 3 seconds.
    func wait(until isDone: () -> Bool) async throws {
        for _ in 0 ..< 150 {
            window.layoutIfNeeded()
            if isDone() {
                return
            }
            try await Task.sleep(for: .milliseconds(20))
        }
        throw TimedOut()
    }

    private static func textFields(in view: UIView) -> [UITextField] {
        (view as? UITextField).map { [$0] } ?? view.subviews.flatMap { textFields(in: $0) }
    }
}
