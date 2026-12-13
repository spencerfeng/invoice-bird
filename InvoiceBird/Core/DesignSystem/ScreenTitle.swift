import SwiftUI

extension View {
    /// A screen's large title in SF Pro Rounded, drawn in the system bar's large-title slot (iOS 26+'s
    /// `.largeTitle` toolbar placement). The bar's own title font can't be changed on iOS 27, and its
    /// appearance APIs are ignored, so the rounded title is our view while the bar stays native. The plain
    /// `navigationTitle` still gives the small title when the bar shrinks, the back button and VoiceOver.
    /// The bar's buttons sit above the large title: that's the iOS 27 layout.
    func screenTitle(_ title: LocalizedStringKey) -> some View {
        navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .largeTitle) {
                    Text(title)
                        .font(.largeTitle.bold())
                        .fontDesign(.rounded)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityAddTraits(.isHeader)
                }
            }
    }
}
