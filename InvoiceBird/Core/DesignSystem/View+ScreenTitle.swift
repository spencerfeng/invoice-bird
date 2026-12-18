import SwiftUI

extension View {
    /// A tab screen's title (boards Invoices, Clients, Settings): the system bar's large title, as in Mail. It sits
    /// under the bar's buttons, shrinks into the bar as the list scrolls under the glass, and is read by
    /// VoiceOver. Its rounded font is set for the whole app (``NavigationBarStyle``).
    func screenTitle(_ title: LocalizedStringKey) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.large)
    }

    /// The same, with a system + in the bar, which VoiceOver reads as `plusLabel` ("New invoice"). Hidden while
    /// `showsPlus` is false.
    func screenTitle(
        _ title: LocalizedStringKey,
        plusLabel: LocalizedStringKey,
        showsPlus: Bool = true,
        onPlus: @escaping () -> Void,
    ) -> some View {
        screenTitle(title)
            .toolbar {
                if showsPlus {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(plusLabel, systemImage: "plus", action: onPlus)
                            .barButtonColour()
                    }
                }
            }
    }
}
