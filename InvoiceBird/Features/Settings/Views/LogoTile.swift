import SwiftUI

/// The business's logo in a 52 pt tile, on white as it prints so a dark logo shows in dark mode too; or, with no
/// logo, a dashed box with `placeholder` (Settings shows "Logo", Your business a picture icon).
struct LogoTile<Placeholder: View>: View {
    let logo: Data?
    @ViewBuilder let placeholder: Placeholder

    var body: some View {
        if let logo, let image = UIImage(data: logo) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .padding(4)
                .frame(width: 52, height: 52)
                .background(.white, in: .rect(cornerRadius: 8))
                .overlay { RoundedRectangle(cornerRadius: 8).strokeBorder(Theme.line, lineWidth: 1) }
                .accessibilityLabel(Text("Logo"))
        } else {
            placeholder
                .foregroundStyle(Theme.secondaryText)
                .frame(width: 52, height: 52)
                .overlay {
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Theme.secondaryText, style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }
                .accessibilityHidden(true)
        }
    }
}
