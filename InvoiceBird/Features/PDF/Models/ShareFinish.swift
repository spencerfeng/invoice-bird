/// What the send flow does when the share sheet reports its result. iOS sends that report and the sheet's closing in
/// either order: Gmail's share extension closes the sheet first (seen on a device, 2026-12-22).
enum ShareFinish: Equatable {
    /// Where the share sheet is when its result comes.
    enum Sheet {
        case open, closed
        /// Closed, and another send or share has started since.
        case replaced
    }

    case nothing
    case close
    /// Asked once the sheet has closed, so SwiftUI doesn't drop the alert.
    case closeThenAsk
    case askNow

    init(sending: Bool, completed: Bool, sheet: Sheet) {
        let asks = sending && completed
        switch sheet {
        case .open: self = asks ? .closeThenAsk : .close
        case .closed: self = asks ? .askNow : .nothing
        // Asking would name the newer invoice; left unasked, it counts as not yet sent, as on a fold.
        case .replaced: self = .nothing
        }
    }
}
