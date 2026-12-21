/// When a field shows its error (DESIGN.md, Saving and validation): only after the user leaves it. An empty field is
/// never red.
struct FieldFeedback<Problem: Equatable>: Equatable {
    /// The problem shown under the field, or nil.
    private(set) var shown: Problem?

    /// Call on every change with the value's problem (nil when valid or empty). A showing problem clears as soon as
    /// it's fixed; a new one waits until the user leaves.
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
