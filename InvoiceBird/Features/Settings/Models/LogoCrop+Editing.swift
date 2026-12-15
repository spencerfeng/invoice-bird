import CoreGraphics

/// A corner of the crop frame.
enum CropCorner: CaseIterable {
    case topLeading, topTrailing, bottomLeading, bottomTrailing
}

/// A side of the crop frame: dragged like a corner, and VoiceOver's crop actions.
enum CropSide: CaseIterable {
    case top, bottom, leading, trailing
}

extension LogoCrop {
    /// The smallest crop: a tenth of the image each way.
    static let minimumShare = 0.1
    /// How much one VoiceOver action trims.
    static let step = 0.05

    /// The crop with `corner` moved by `translation` (a share of the image) from where it was, kept inside the
    /// image and never under a tenth of it.
    func moving(_ corner: CropCorner, by translation: CGSize) -> LogoCrop {
        var left = x, top = y, right = x + width, bottom = y + height
        let dx = Double(translation.width), dy = Double(translation.height)
        let minimum = Self.minimumShare
        switch corner {
        case .topLeading:
            left = min(max(0, left + dx), right - minimum)
            top = min(max(0, top + dy), bottom - minimum)
        case .topTrailing:
            right = max(min(1, right + dx), left + minimum)
            top = min(max(0, top + dy), bottom - minimum)
        case .bottomLeading:
            left = min(max(0, left + dx), right - minimum)
            bottom = max(min(1, bottom + dy), top + minimum)
        case .bottomTrailing:
            right = max(min(1, right + dx), left + minimum)
            bottom = max(min(1, bottom + dy), top + minimum)
        }
        return LogoCrop(x: left, y: top, width: right - left, height: bottom - top)
    }

    /// The crop with `side` moved by the drag (only its own direction counts), kept inside the image and never
    /// under a tenth of it.
    func moving(_ side: CropSide, by translation: CGSize) -> LogoCrop {
        switch side {
        case .top: moving(.topLeading, by: CGSize(width: 0, height: translation.height))
        case .bottom: moving(.bottomTrailing, by: CGSize(width: 0, height: translation.height))
        case .leading: moving(.topLeading, by: CGSize(width: translation.width, height: 0))
        case .trailing: moving(.bottomTrailing, by: CGSize(width: translation.width, height: 0))
        }
    }

    /// The crop with `side` moved in by one step.
    func trimming(_ side: CropSide) -> LogoCrop {
        switch side {
        case .top, .leading: moving(side, by: CGSize(width: Self.step, height: Self.step))
        case .bottom, .trailing: moving(side, by: CGSize(width: -Self.step, height: -Self.step))
        }
    }
}
