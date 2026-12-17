import SwiftUI

extension View {
    /// "Your business arrived from iCloud", on the iPhone that set up while waiting (``AppNavigation``). Put it at
    /// the top of the window: the screens restart as the replaced business is tidied away, and an alert anywhere
    /// in or around them is closed by that, which counts as seen.
    func businessArrivedAlert(_ navigation: AppNavigation?) -> some View {
        modifier(BusinessArrivedAlert(navigation: navigation))
    }
}

private struct BusinessArrivedAlert: ViewModifier {
    let navigation: AppNavigation?

    func body(content: Content) -> some View {
        content.alert("Your business arrived from iCloud", isPresented: Binding(
            get: { navigation?.showsBusinessArrived ?? false },
            set: { navigation?.showsBusinessArrived = $0 },
        )) {
            Button("OK") {}
        } message: {
            Text(
                """
                It replaces anything you set up while waiting. Invoices and clients from both are kept; check the \
                numbers of invoices made while waiting.
                """
            )
        }
    }
}
