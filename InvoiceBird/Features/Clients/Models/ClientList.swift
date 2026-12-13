import Foundation
import InvoiceKit

/// The rows of the Clients list (board Clients), from the clients the screen's query found and what's typed in
/// the search field.
struct ClientList {
    struct Row: Identifiable {
        let client: Client
        let name: String
        let email: String?
        /// "HP" for Harbor & Pine.
        let initials: String
        /// What the client owes and the count under it, from their invoices' status today.
        let balance: ClientBalance

        var id: Client.ID {
            client.id
        }
    }

    let rows: [Row]

    /// Keeps the clients whose name, contact or email contains `search`, ignoring case and accents; blank search
    /// keeps them all, in the order given.
    @MainActor
    init(clients: [Client], today: Date, calendar: Calendar, search: String) {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        rows = clients
            .filter { query.isEmpty || Self.matches($0, query) }
            .map { client in
                Row(
                    client: client,
                    name: client.name,
                    email: client.email,
                    initials: ClientInitials.of(client.name),
                    balance: Self.balance(of: client, today: today, calendar: calendar),
                )
            }
    }

    /// The row's amount: "$4,850.00", or "$1,200.00 + EUR 300.00" for several currencies with your own first,
    /// in the iPhone's own style. Zero in your own currency when nothing is owed.
    static func amountText(_ owed: [Money], yourCurrency: Currency?, locale: Locale) -> String {
        let amounts = owed.isEmpty ?
            [yourCurrency].compactMap { $0.map(Money.zero) } :
            owed.filter { $0.currency == yourCurrency } + owed.filter { $0.currency != yourCurrency }
        return amounts
            .map { $0.amount.formatted(.currency(code: $0.currency.code).locale(locale)) }
            .joined(separator: " + ")
    }

    @MainActor
    private static func matches(_ client: Client, _ query: String) -> Bool {
        [client.name, client.contactName, client.email].compactMap(\.self).contains {
            $0.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
    }

    /// An invoice whose total can't be worked out (an unknown currency code) is left out rather than shown wrong.
    @MainActor
    private static func balance(of client: Client, today: Date, calendar: Calendar) -> ClientBalance {
        ClientBalance((client.invoices ?? []).compactMap { invoice in
            guard let total = try? invoice.totals().total else { return nil }
            return ClientBalance.Entry(status: invoice.status(today: today, calendar: calendar), total: total)
        })
    }
}
