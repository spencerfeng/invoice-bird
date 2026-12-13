import SwiftUI

/// The top of a setup step (board Onboarding): a 44 pt back circle and the three-step page dots. The current
/// step's dot is a 22 pt pill; dots up to it are the accent, the rest the line grey.
struct SetupHeader: View {
    /// 0 for Welcome, 1 for Your business, 2 for Tax.
    let page: Int
    var onBack: (() -> Void)?

    var body: some View {
        ZStack {
            HStack {
                if let onBack {
                    CircleButton(title: "Back", systemImage: "chevron.left", action: onBack)
                }
                Spacer()
            }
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
        .frame(height: 44)
        .padding(.horizontal, 24)
        .padding(.top, 6)
    }
}
