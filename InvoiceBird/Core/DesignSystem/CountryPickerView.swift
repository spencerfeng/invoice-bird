import InvoiceKit
import SwiftUI

/// Country picker (board OnboardCountry): a close circle, a search box, the iPhone's region first, then every
/// country, on the page background in cards. Used for the business's country in setup and for a client's.
struct CountryPickerView: View {
    let countries: CountryList
    @Binding var selection: String?
    /// The help under the list, which depends on what the country is for.
    let footnote: String
    /// Setup shows each country's currency (the country sets it); a client's country doesn't.
    var showsCurrency = true
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                Text("Country")
                    .font(.callout.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                HStack {
                    CircleButton(title: "Close", systemImage: "xmark") { dismiss() }
                    Spacer()
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
            TextField("Search countries", text: $search, prompt: Text("Search"))
                .font(.callout)
                .autocorrectionDisabled()
                .padding(.horizontal, 12)
                .frame(minHeight: 38)
                .background(Theme.field, in: .rect(cornerRadius: 10))
                .padding(.horizontal, 16)
                .padding(.bottom, 10)
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if search.trimmingCharacters(in: .whitespaces).isEmpty, let suggested = countries.suggested {
                        SectionCaption(text: String(localized: "From your iPhone's region"))
                        Card { row(suggested) }
                            .padding(.bottom, 16)
                        SectionCaption(text: String(localized: "All countries"))
                    }
                    let matches = countries.search(search)
                    Card {
                        ForEach(matches) { country in
                            row(country)
                            if country.id != matches.last?.id {
                                CardDivider()
                            }
                        }
                    }
                    Footnote(text: footnote)
                        .padding(.top, 10)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 30)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Theme.background)
        .presentationBackground(Theme.background)
    }

    private func row(_ country: CountryList.Country) -> some View {
        Button {
            selection = country.code
            dismiss()
        } label: {
            CardRow {
                Text(verbatim: CountryFlag.label(code: country.code, name: country.name))
                Spacer()
                if showsCurrency {
                    Text(verbatim: country.currencyLabel)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                }
                if country.code == selection {
                    Image(systemName: "checkmark")
                        .font(.footnote.bold())
                        .foregroundStyle(Theme.accent)
                        .accessibilityHidden(true)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(country.code == selection ? .isSelected : [])
    }
}

#Preview("Country") {
    CountryPickerView(
        countries: CountryList(locale: Locale(identifier: "en_AU")),
        selection: .constant("AU"),
        footnote: "Your country sets the currency and the tax name.",
    )
}

#Preview("Country, dark") {
    CountryPickerView(
        countries: CountryList(locale: Locale(identifier: "en_AU")),
        selection: .constant("AU"),
        footnote: "Your country sets the currency and the tax name.",
    )
    .preferredColorScheme(.dark)
}
