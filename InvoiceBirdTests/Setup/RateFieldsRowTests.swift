@testable import Invoice_Bird
import SwiftUI
import Testing

/// A rate's fields in setup as drawn: a second part's, the narrowest, being inset and having a remove button.
@MainActor
struct RateFieldsRowTests {
    /// The narrowest, the usual and the widest iPhone, less the 16 pt margins and the second part's 16 pt inset.
    nonisolated static let widths: [CGFloat] = [327, 354, 392]
    nonisolated static let sizes: [DynamicTypeSize] = [.xSmall, .large, .xxxLarge, .accessibility1, .accessibility5]

    @Test(arguments: widths, sizes)
    func `the % sign is drawn whole`(width: CGFloat, size: DynamicTypeSize) throws {
        let sign = Text(verbatim: "%").font(.subheadline).foregroundStyle(Theme.secondaryText).padding(8)
        let whole = try signWidth(in: DrawnView(sign, size: size))
        let drawn = try signWidth(in: DrawnView(row(width), size: size))
        #expect(whole > 0)
        #expect(abs(drawn - whole) <= 2, "\(drawn) of \(whole) pixels")
    }

    @Test(arguments: widths, sizes)
    func `the name has room to be read`(width: CGFloat, size: DynamicTypeSize) throws {
        let drawn = try DrawnView(row(width), size: size)
        let field = try RGB(.field)
        // Just inside the first field's top edge, below its rounded corners and above its text.
        let top = try #require(drawn.lines.firstIndex { $0.contains { $0.isNear(field) } }) + Int(4 * drawn.scale)
        let name = drawn.lines[top].drop { !$0.isNear(field) }.prefix { $0.isNear(field) }
        #expect(CGFloat(name.count) / drawn.scale >= 100)
    }

    /// 272 is a 320 pt screen: Display Zoom on the smaller iPhones.
    @Test(arguments: [272] + widths, sizes)
    func `the longest rate shows in full without widening the row`(width: CGFloat, size: DynamicTypeSize) async throws {
        let screen = try await RowScreen(row(percent: "99.999"), width: width, size)
        let text = try #require(screen.percent.attributedText).size().width
        #expect(screen.percent.bounds.width >= text)
        #expect(screen.fittingWidth <= width)
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility5])
    func `with the name above, its error goes between it and the rate`(size: DynamicTypeSize) async throws {
        let fine = try await RowScreen(row(), width: 327, size).percentTop
        let nameError = try await RowScreen(row(nameError: "Give it a name."), width: 327, size).percentTop
        let percentError = try await RowScreen(row(percentError: "Too high."), width: 327, size).percentTop
        #expect(nameError > fine + 10)
        #expect(abs(percentError - fine) < 1, "a rate's error goes under the rate")
    }

    @Test(arguments: widths, sizes)
    func `the remove icon stays inside the row's margin`(width: CGFloat, size: DynamicTypeSize) throws {
        let danger = try RGB(.danger)
        let drawn = try DrawnView(row(width), size: size)
        let last = try #require(drawn.columns { $0.isNear(danger) }.last)
        #expect(CGFloat(last) / drawn.scale <= width - Theme.rowPadding)
    }

    private func row(_ width: CGFloat) -> some View {
        row().frame(width: width)
    }

    private func row(percent: String = "", nameError: String? = nil, percentError: String? = nil) -> RateFieldsRow {
        RateFieldsRow(
            name: .init("Name", text: .constant("PST"), error: nameError),
            namePrompt: Text(verbatim: "Name"),
            percent: .init("Rate", text: .constant(percent), error: percentError),
            removeTitle: "Remove",
        ) {}
    }

    /// The span in pixels of what's drawn in the sign's grey, which nothing else in the row uses.
    private func signWidth(in drawn: DrawnView) throws -> Int {
        let gray = try RGB(.secondaryText)
        let columns = drawn.columns { $0.isNear(gray) }
        guard let first = columns.first, let last = columns.last else { return 0 }
        return last - first + 1
    }
}

/// The row on screen in a window, where its text fields are real; an image renderer draws only placeholders.
@MainActor
private final class RowScreen {
    let percent: UITextField
    let percentTop: CGFloat
    /// The width the row takes when offered the screen's.
    let fittingWidth: CGFloat
    private let window: UIWindow

    init(_ row: RateFieldsRow, width: CGFloat, _ size: DynamicTypeSize) async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let content = row.frame(maxHeight: .infinity, alignment: .top).ignoresSafeArea()
            .environment(\.dynamicTypeSize, size)
        let host = UIHostingController(rootView: content)
        window = UIWindow(windowScene: scene)
        window.rootViewController = host
        window.isHidden = false
        window.frame = CGRect(x: 0, y: 0, width: width, height: 900)
        window.layoutIfNeeded()
        var fields = Self.textFields(in: window)
        for _ in 0 ..< 100 where fields.count < 2 {
            try await Task.sleep(for: .milliseconds(20))
            window.layoutIfNeeded()
            fields = Self.textFields(in: window)
        }
        // The name comes first, above or to the left.
        percent = try #require(fields.count == 2 ? fields.last : nil)
        percentTop = percent.convert(percent.bounds, to: window).minY
        fittingWidth = host.sizeThatFits(in: CGSize(width: width, height: 900)).width
    }

    private static func textFields(in view: UIView) -> [UITextField] {
        (view as? UITextField).map { [$0] } ?? view.subviews.flatMap { textFields(in: $0) }
    }
}
