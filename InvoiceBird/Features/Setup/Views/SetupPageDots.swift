import SwiftUI

/// The three-step page dots in a setup step's bar (board Onboarding). The current step's dot is a 22 pt pill;
/// dots up to it are the accent, the rest the line grey.
struct SetupPageDots: View {
    /// 0 for Welcome, 1 for Your business, 2 for Tax.
    let page: Int

    var body: some View {
        HStack(spacing: 6) {
            ForEach(0 ..< 3, id: \.self) { index in
                Capsule()
                    .fill(index <= page ? Theme.accent : Theme.line)
                    .frame(width: index == page ? 22 : 8, height: 8)
            }
        }
        .accessibilityElement()
        .accessibilityLabel(Text("Step \(page + 1) of 3"))
    }
}
