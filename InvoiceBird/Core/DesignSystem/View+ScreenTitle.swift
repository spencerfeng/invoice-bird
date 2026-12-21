import SwiftUI

extension View {
    /// A tab screen's large system title, as in Mail; it shrinks into the bar on scroll. The rounded font is set
    /// app-wide (``NavigationBarStyle``). `displayMode` is `.inlineLarge` in the Duo's list column.
    func screenTitle(_ title: LocalizedStringKey, displayMode: ToolbarTitleDisplayMode = .large) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Theme.background)
            .navigationTitle(title)
            .toolbarTitleDisplayMode(displayMode)
    }

    /// The same, with a system + that VoiceOver reads as `plusLabel`, hidden while `showsPlus` is false.
    func screenTitle(
        _ title: LocalizedStringKey,
        plusLabel: LocalizedStringKey,
        showsPlus: Bool = true,
        displayMode: ToolbarTitleDisplayMode = .large,
        onPlus: @escaping () -> Void,
    ) -> some View {
        screenTitle(title, displayMode: displayMode)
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
