@testable import Invoice_Bird
import SwiftUI
import Testing

@MainActor
struct NumberFieldRowTests {
    @Test func `typing starts at the end of the number`() async throws {
        let screen = try await NumberRowScreen(text: "19.80")
        // Until it's focused, a tap on the number belongs to the row, so it can't place the cursor mid-number.
        #expect(screen.fieldTakesTaps == false)

        try await screen.focus()

        let selection = try #require(screen.field.selectedTextRange)
        #expect(selection.isEmpty)
        #expect(screen.field.compare(selection.end, to: screen.field.endOfDocument) == .orderedSame)
        #expect(screen.fieldTakesTaps)

        screen.field.insertText("5")
        #expect(screen.state.text == "19.805")
    }

    @Test func `a number changed while typing leaves the cursor at its end`() async throws {
        let screen = try await NumberRowScreen(text: "1000")
        try await screen.focus()

        // As picking a recent item does.
        screen.state.text = "1"
        try await screen.wait { screen.field.text == "1" }

        screen.field.insertText("2")
        #expect(screen.state.text == "12")
    }

    @Test func `the clear button takes room only while typing a number`() async throws {
        let screen = try await NumberRowScreen(text: "1")
        let resting = screen.fieldTrailing
        try await screen.focus()
        try await screen.wait { screen.fieldTrailing < resting - 10 }

        try screen.tapClear()
        try await screen.wait { abs(screen.fieldTrailing - resting) < 1 }
        #expect(screen.state.text.isEmpty)
        #expect(screen.field.isFirstResponder)
    }

    @Test(arguments: [DynamicTypeSize.accessibility1, .accessibility5])
    func `at accessibility sizes a long number stays in the row, which keeps its height`(
        size: DynamicTypeSize
    ) async throws {
        let screen = try await NumberRowScreen(text: "1234567.8912", size: size)
        let top = screen.fieldMiddle
        #expect(screen.fieldTrailing <= NumberRowScreen.width - Theme.rowPadding)

        try await screen.focus()

        // The clear button is at the row's end, whatever the number's length.
        try await screen.wait { screen.fieldTrailing < NumberRowScreen.width - Theme.rowPadding - 20 }
        #expect(screen.fieldTrailing > NumberRowScreen.width - 60)
        #expect(abs(screen.fieldMiddle - top) < 1)
    }
}

/// The row on screen, with its field.
@MainActor
private struct NumberRowScreen {
    @Observable final class State {
        var text: String
        var wantsFocus = false

        init(text: String) {
            self.text = text
        }
    }

    private struct Host: View {
        @Bindable var state: State
        @FocusState private var focus: Int?

        var body: some View {
            NumberFieldRow(title: "Quantity", text: $state.text, prompt: "0", focus: $focus, field: 0)
                .onChange(of: state.wantsFocus) { focus = 0 }
        }
    }

    static let width: CGFloat = 343

    let state: State
    let field: UITextField
    private let screen: HostedView

    init(text: String, size: DynamicTypeSize = .large) async throws {
        state = State(text: text)
        screen = try HostedView(Host(state: state), width: Self.width, size: size)
        field = try #require(await screen.textFields(1).first)
    }

    var fieldTrailing: CGFloat {
        screen.frame(of: field).maxX
    }

    var fieldMiddle: CGFloat {
        screen.frame(of: field).midY
    }

    /// Presses the clear button as VoiceOver does.
    func tapClear() throws {
        let button = try #require(Self.element(labelled: "Clear text", in: screen.window))
        #expect(button.accessibilityActivate())
    }

    private static func element(labelled label: String, in parent: NSObject) -> NSObject? {
        if parent.accessibilityLabel == label {
            return parent
        }
        let elements = (parent.accessibilityElements ?? []).compactMap { $0 as? NSObject }
        let children = elements + ((parent as? UIView)?.subviews ?? [])
        return children.lazy.compactMap { element(labelled: label, in: $0) }.first
    }

    var fieldTakesTaps: Bool {
        let frame = screen.frame(of: field)
        let hit = screen.window.hitTest(CGPoint(x: frame.midX, y: frame.midY), with: nil)
        return hit?.isDescendant(of: field) == true
    }

    func focus() async throws {
        state.wantsFocus = true
        try await wait { field.isFirstResponder && fieldTakesTaps }
    }

    func wait(until isDone: () -> Bool) async throws {
        try await screen.wait(until: isDone)
    }
}
