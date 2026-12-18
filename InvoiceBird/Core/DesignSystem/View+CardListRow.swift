import SwiftUI

extension View {
    /// A list row drawn as its own card on the page background: no separator, 16 pt from the screen's edges.
    func cardListRow(top: CGFloat = 4, bottom: CGFloat = 4) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}
