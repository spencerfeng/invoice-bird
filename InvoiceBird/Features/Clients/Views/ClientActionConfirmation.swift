import SwiftUI

/// Confirms a client's Delete or Archive (DESIGN.md, Clients: red, confirmed, Archive naming the invoice count),
/// then does it. The dialog shows the request's own words, taken when it opened.
struct ClientActionConfirmation: ViewModifier {
    @Binding var request: ClientActionRequest?
    var onDone: () -> Void = {}

    /// The request on screen, kept until the dialog has closed so its words don't vanish as it animates away.
    @State private var shown: ClientActionRequest?
    @State private var isPresented = false
    @State private var saveFailed = false

    func body(content: Content) -> some View {
        content
            .confirmationDialog(
                Text(verbatim: shown?.title ?? ""),
                isPresented: $isPresented,
                titleVisibility: .visible,
                presenting: shown,
            ) { request in
                Button(role: .destructive) {
                    do {
                        try request.confirm()
                        onDone()
                    } catch {
                        saveFailed = true
                    }
                } label: {
                    Text(verbatim: request.title)
                }
            } message: { request in
                Text(verbatim: request.message)
            }
            .onChange(of: request?.id) {
                guard let request else { return }
                shown = request
                isPresented = true
            }
            .onChange(of: isPresented) { _, presented in
                if !presented {
                    request = nil
                }
            }
            .saveFailedAlert(isPresented: $saveFailed)
    }
}

extension View {
    /// Shows the confirmation whenever `request` is set, and clears it when the dialog closes.
    func confirmClientAction(_ request: Binding<ClientActionRequest?>, onDone: @escaping () -> Void = {}) -> some View {
        modifier(ClientActionConfirmation(request: request, onDone: onDone))
    }
}
