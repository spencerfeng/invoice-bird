import SwiftUI

/// The boards' search box (Clients, Invoices): a white card with a hairline border, 42 pt tall.
struct SearchField: View {
    @Binding var text: String
    /// What VoiceOver calls the field.
    let label: LocalizedStringKey
    let prompt: LocalizedStringKey

    var body: some View {
        TextField(label, text: $text, prompt: Text(prompt))
            .font(.subheadline)
            .autocorrectionDisabled()
            .textInputAutocapitalization(.never)
            .submitLabel(.search)
            .padding(.horizontal, Theme.rowPadding)
            .frame(minHeight: 42)
            .background(Theme.card, in: .rect(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(Theme.line, lineWidth: 1) }
    }
}

extension View {
    /// A list row drawn as its own card on the page background: no separator, 16 pt from the screen's edges.
    func cardListRow(top: CGFloat = 4, bottom: CGFloat = 4) -> some View {
        listRowInsets(EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
    }
}
