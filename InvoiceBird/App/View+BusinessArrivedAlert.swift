import SwiftUI

extension View {
    /// Tells the iPhone that set up while waiting that iCloud's business arrived (``AppNavigation``). At the top of the
    /// window: the screens restart as the old business is tidied, closing any alert inside them.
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
