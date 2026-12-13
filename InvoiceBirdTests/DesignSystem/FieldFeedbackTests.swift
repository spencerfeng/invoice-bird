@testable import Invoice_Bird
import Testing

struct FieldFeedbackTests {
    @Test func `a problem shows only once the user leaves the field`() {
        var feedback = FieldFeedback<String>()
        feedback.edited(problem: "Enter a rate from 0 to 100%.")
        #expect(feedback.shown == nil)

        feedback.left(problem: "Enter a rate from 0 to 100%.")
        #expect(feedback.shown == "Enter a rate from 0 to 100%.")
    }

    @Test func `a shown problem clears as soon as the value is valid`() {
        var feedback = FieldFeedback<String>()
        feedback.left(problem: "Enter a rate from 0 to 100%.")

        feedback.edited(problem: nil)
        #expect(feedback.shown == nil)
    }

    @Test func `a shown problem follows the value while typing`() {
        var feedback = FieldFeedback<String>()
        feedback.left(problem: "Enter a rate from 0 to 100%.")

        feedback.edited(problem: "Use up to 3 decimals.")
        #expect(feedback.shown == "Use up to 3 decimals.")
    }

    @Test func `once cleared, a new problem waits for the user to leave again`() {
        var feedback = FieldFeedback<String>()
        feedback.left(problem: "Enter a rate from 0 to 100%.")
        feedback.edited(problem: nil)

        feedback.edited(problem: "Enter a rate from 0 to 100%.")
        #expect(feedback.shown == nil)
    }
}
