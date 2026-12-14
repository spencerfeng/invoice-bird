import SwiftUI

/// Currency for new invoices: every real currency by code and name, the business's own first, searchable.
/// Invoices already made keep theirs.
struct CurrencyPickerView: View {
    let selection: String
    let onPick: (String) -> Void
    @State private var search = ""
    @State private var choices: [String] = []
    @Environment(\.dismiss) private var dismiss

    private var shown: [String] {
        let query = search.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else { return choices }
        return choices.filter { $0.localizedStandardContains(query) || name(of: $0).localizedStandardContains(query) }
    }

    var body: some View {
        List {
            Section {
                ForEach(shown, id: \.self) { code in
                    Button {
                        onPick(code)
                        dismiss()
                    } label: {
                        HStack {
                            Text(verbatim: code).fontWeight(.semibold).frame(width: 52, alignment: .leading)
                            Text(verbatim: name(of: code)).foregroundStyle(Theme.secondaryText)
                            Spacer()
                            if code == selection {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(Theme.accent)
                                    .accessibilityHidden(true)
                            }
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(code == selection ? .isSelected : [])
                }
            } footer: {
                Text("For new invoices. Invoices you've already made keep their currency.")
            }
        }
        .searchable(text: $search, prompt: Text("Search currencies"))
        .task { choices = SettingsModel.currencyChoices(yours: selection) }
        .navigationTitle("Currency")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func name(of code: String) -> String {
        Locale(identifier: "en").localizedString(forCurrencyCode: code) ?? code
    }
}

#Preview("Currency") {
    NavigationStack { CurrencyPickerView(selection: "AUD") { _ in } }
}

#Preview("Currency, dark") {
    NavigationStack { CurrencyPickerView(selection: "AUD") { _ in } }
        .preferredColorScheme(.dark)
}
