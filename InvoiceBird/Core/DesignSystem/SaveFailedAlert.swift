import SwiftUI

extension View {
    /// "Couldn't Save": shown when a main button's save throws, so a failed save is never silent.
    func saveFailedAlert(isPresented: Binding<Bool>) -> some View {
        alert("Couldn't Save", isPresented: isPresented) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Your details weren't saved. Please try again.")
        }
    }
}
