#if DEBUG
    import SwiftUI

    /// Shows the same controls in light and dark, one above the other, for previews.
    struct LightAndDark<Content: View>: View {
        @ViewBuilder let content: Content

        var body: some View {
            VStack(spacing: 0) {
                panel(.light)
                panel(.dark)
            }
        }

        private func panel(_ scheme: ColorScheme) -> some View {
            VStack { content }
                .padding()
                .frame(maxWidth: .infinity)
                .background(Color(.systemBackground))
                .environment(\.colorScheme, scheme)
        }
    }
#endif
