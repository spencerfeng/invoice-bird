import SwiftUI

/// A setup step's title (28 pt heavy, rounded) and the 15 pt grey line under it, 8 pt further in than the cards.
struct StepTitle: View {
    let title: String
    let subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: title)
                .font(.title.weight(.heavy))
                .fontDesign(.rounded)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: subtitle)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 8)
    }
}
