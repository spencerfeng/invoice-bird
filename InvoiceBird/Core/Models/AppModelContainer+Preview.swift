#if DEBUG
    import Foundation
    import InvoiceKit
    import SwiftData

    @MainActor
    extension AppModelContainer {
        /// Preview sample data matching the boards: an Australian GST-registered business, five clients, an invoice in
        /// every status. In memory, never synced, Debug only: wrap each `#Preview` using it in `#if DEBUG`.
        static var preview: ModelContainer {
            do {
                return try makePreview(today: .now)
            } catch {
                fatalError("Couldn't build the preview store: \(error)")
            }
        }

        /// The preview store with dates placed around `today`, so the statuses come out the same on any day.
        static func makePreview(today: Date, calendar: Calendar = .current) throws -> ModelContainer {
            let container = try inMemory()
            try PreviewData(context: container.mainContext, today: today, calendar: calendar).insert()
            return container
        }
    }

    /// Builds the preview store's contents.
    @MainActor
    private struct PreviewData {
        let context: ModelContext
        let today: Date
        let calendar: Calendar

        struct Line {
            var name = ""
            var text = ""
            let quantity: Decimal
            let price: Decimal
            let rate: TaxRate
        }

        func insert() throws {
            let profile = makeProfile()
            let gst = rate("GST", 10)
            let gstFree = rate("GST free", 0)
            profile.defaultTaxRate = gst
            let harbor = client("Harbor & Pine", "accounts@harborpine.example")
            let northwindStudio = client("Northwind Studio", "billing@northwind.example")
            let okafor = client("Okafor Legal", "office@okafor.example")
            let brightPath = client("Bright Path Co.", "finance@brightpath.example")

            try insertBoardInvoice(for: northwindStudio, profile: profile, gst: gst, gstFree: gstFree)

            let overdue = invoice(
                "INV-0041",
                for: harbor,
                issued: -23,
                due: -9,
                lines: [Line(name: "Menu design", quantity: 1, price: 1200, rate: gst)],
            )
            try overdue.markSent(at: days(-23), settings: profile)

            _ = invoice("INV-0043", for: client("Lumen Coffee", "hello@lumen.example"), issued: 0, due: 14, lines: [
                Line(text: "Label illustration", quantity: 1, price: 680, rate: gst)
            ])

            let paid = invoice(
                "INV-0040",
                for: okafor,
                issued: -30,
                due: -16,
                lines: [
                    Line(text: "Website refresh", quantity: 1, price: 3150, rate: gst)
                ],
            )
            try paid.markSent(at: days(-30), settings: profile)
            // Early this month, so the chart's This month shows it whatever the date.
            try paid.markPaid(on: min(paidDay(monthsAgo: 0), today))

            let sent = invoice(
                "INV-0039",
                for: brightPath,
                issued: -7,
                due: 7,
                lines: [
                    Line(text: "Campaign design", quantity: 1, price: 4850, rate: gst)
                ],
            )
            try sent.markSent(at: days(-7), settings: profile)

            try insertVoid(for: harbor, profile: profile, rate: gst)
            let paidHistory: [(Client, Decimal)] = [
                (northwindStudio, 2400), (okafor, 3300), (brightPath, 2900), (northwindStudio, 3700),
                (harbor, 3500), (okafor, 4100), (northwindStudio, 3800), (brightPath, 4300),
                (okafor, 4000), (northwindStudio, 4600), (harbor, 4080),
            ]
            try insertPaidHistory(paidHistory, profile: profile, rate: gstFree)
            insertSavedItems(gst: gst, gstFree: gstFree)

            try context.save()
        }

        /// One of each kind: tax on top, tax inside, no tax, and one that goes by its description.
        private func insertSavedItems(gst: TaxRate, gstFree: TaxRate) {
            let items = [
                SavedItem(
                    name: "1 year web hosting",
                    itemDescription: "Hosting, domain and SSL certificate for 12 months",
                    unitPrice: 240,
                    taxRate: gst,
                    createdAt: days(-6),
                ),
                SavedItem(
                    name: "Brand identity design",
                    itemDescription: "Logo, palette and type guide",
                    unitPrice: 1980,
                    amountsAre: .inclusive,
                    taxRate: gst,
                    createdAt: days(-7),
                ),
                SavedItem(name: "Council permit fee", unitPrice: 120, taxRate: nil, createdAt: days(-20)),
                SavedItem(
                    itemDescription: "Website design, per page",
                    unitPrice: 150,
                    taxRate: gstFree,
                    createdAt: days(-9),
                ),
            ]
            items.forEach(context.insert)
        }

        /// The board's invoice: one item with a name, one that goes by its description.
        private func insertBoardInvoice(
            for northwindStudio: Client,
            profile: BusinessProfile,
            gst: TaxRate,
            gstFree: TaxRate,
        ) throws {
            let northwind = invoice(
                "INV-0042",
                for: northwindStudio,
                issued: -6,
                due: 8,
                lines: [
                    Line(
                        name: "Brand identity design",
                        text: "Logo, palette and type guide",
                        quantity: 1,
                        price: 1800,
                        rate: gst,
                    ),
                    Line(text: "Website design, per page", quantity: 4, price: 150, rate: gstFree),
                ],
            )
            northwind.amountsAre = .exclusive
            try northwind.markSent(at: days(-6), settings: profile)
        }

        /// A cancelled poster: void, so it counts in no total.
        private func insertVoid(for harbor: Client, profile: BusinessProfile, rate gst: TaxRate) throws {
            let void = invoice(
                "INV-0038",
                for: harbor,
                issued: -40,
                due: -26,
                lines: [Line(text: "Poster, cancelled", quantity: 1, price: 450, rate: gst)],
            )
            try void.markSent(at: days(-40), settings: profile)
            try void.void(at: days(-38))
        }

        /// A year of payments for the chart: one paid invoice in each of the 11 months before this one ($40,680), so
        /// with this month's $3,150 it matches the board's $43,830.
        private func insertPaidHistory(
            _ history: [(Client, Decimal)],
            profile: BusinessProfile,
            rate gstFree: TaxRate,
        ) throws {
            for (index, (client, amount)) in history.enumerated() {
                let monthsAgo = history.count - index
                let paidOn = paidDay(monthsAgo: monthsAgo)
                let offset = calendar.dateComponents([.day], from: today, to: paidOn).day ?? 0
                let past = invoice(
                    String(format: "INV-%04d", 27 + index),
                    for: client,
                    issued: offset - 14,
                    due: offset,
                    lines: [Line(text: "Design retainer", quantity: 1, price: amount, rate: gstFree)],
                )
                try past.markSent(at: days(offset - 14), settings: profile)
                try past.markPaid(on: paidOn)
            }
        }

        /// The 10th of the month `monthsAgo` months before this one.
        private func paidDay(monthsAgo: Int) -> Date {
            let month = calendar.date(byAdding: .month, value: -monthsAgo, to: today) ?? today
            var parts = calendar.dateComponents([.year, .month], from: month)
            parts.day = 10
            parts.hour = 12
            return calendar.date(from: parts) ?? month
        }

        private func days(_ offset: Int) -> Date {
            calendar.date(byAdding: .day, value: offset, to: today) ?? today
        }

        private func makeProfile() -> BusinessProfile {
            let profile = BusinessProfile(name: "Your Business")
            profile.countryCode = "AU"
            profile.currencyCode = "AUD"
            profile.paperSize = .a4
            profile.taxID = "00 000 000 000"
            profile.email = "you@business.com"
            profile.paymentDetails = "Bank · BSB · account number"
            profile.nextInvoiceNumber = "0044"
            context.insert(profile)
            return profile
        }

        private func rate(_ name: String, _ percent: Decimal) -> TaxRate {
            let rate = TaxRate(name: name, percent: percent)
            context.insert(rate)
            return rate
        }

        private func client(_ name: String, _ email: String) -> Client {
            let client = Client(name: name)
            client.email = email
            client.address = PostalAddress(
                street: "12 Harbour Street",
                city: "Surry Hills",
                state: "NSW",
                postcode: "2010",
                countryCode: "AU",
            )
            context.insert(client)
            return client
        }

        /// An invoice with prices including GST unless changed after.
        private func invoice(_ number: String, for client: Client, issued: Int, due: Int, lines: [Line]) -> Invoice {
            let invoice = Invoice(number: number, currencyCode: "AUD", issueDate: days(issued), dueDate: days(due))
            invoice.amountsAre = .inclusive
            invoice.notes = "Thanks for your business. Payment by bank transfer."
            // Made and last changed on its issue date, so Activity and "edited" read true in previews.
            invoice.createdAt = days(issued)
            invoice.updatedAt = days(issued)
            context.insert(invoice)
            invoice.client = client
            for line in lines {
                invoice.addLine(LineItem(
                    name: line.name,
                    itemDescription: line.text,
                    quantity: line.quantity,
                    unitPrice: line.price,
                    taxRate: line.rate,
                ))
            }
            return invoice
        }
    }
#endif
