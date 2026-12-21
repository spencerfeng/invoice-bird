/// The steps of first-launch setup, in order (DESIGN.md, First launch).
enum SetupStep: Hashable, CaseIterable {
    case welcome
    case business
    case tax
    /// The last screen, shown once right after finishing.
    case done
}
