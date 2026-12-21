/// The steps of first-launch setup, in order (DESIGN.md, First launch).
enum SetupStep: Hashable, CaseIterable {
    case welcome
    case business
    case tax
    /// "You're All Set", shown once right after Finish Setup.
    case done
}
