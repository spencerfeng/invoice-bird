/// When a field shows its error (DESIGN.md, Saving and validation): not while the user is typing, only once
/// they leave the field. An empty field has no problem, so it is never red.
struct FieldFeedback<Problem: Equatable>: Equatable {
    /// The problem shown under the field, or nil.
    private(set) var shown: Problem?

    /// Call on every change, with the value's current problem (nil when valid or empty). A problem already
    /// showing follows the value and clears as soon as it is valid; a new one waits until the user leaves.
    mutating func edited(problem: Problem?) {
        if shown != nil {
            shown = problem
        }
    }

    /// Call when the field loses focus.
    mutating func left(problem: Problem?) {
        shown = problem
    }
}
