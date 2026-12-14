#if DEBUG
    import Foundation
    import InvoiceKit
    import SwiftData

    @MainActor
    extension AppModelContainer {
        /// Sample data for SwiftUI previews, matching the design boards: an Australian business registered for
        /// GST, five clients, and an invoice in every status. In memory, never synced, Debug builds only.
        /// Wrap every `#Preview` that uses it in `#if DEBUG`.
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
            let text: String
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

            let northwind = invoice(
                "INV-0042",
                for: client("Northwind Studio", "billing@northwind.example"),
                issued: -6,
                due: 8,
                lines: [
                    Line(text: "Brand identity design", quantity: 1, price: 1800, rate: gst),
                    Line(text: "Website design, per page", quantity: 4, price: 150, rate: gstFree),
                ],
            )
            northwind.amountsAre = .exclusive
            try northwind.markSent(at: days(-6), settings: profile)

            let overdue = invoice(
                "INV-0041",
                for: harbor,
                issued: -23,
                due: -9,
                lines: [Line(text: "Menu design", quantity: 1, price: 1200, rate: gst)],
            )
            try overdue.markSent(at: days(-23), settings: profile)

            _ = invoice("INV-0043", for: client("Lumen Coffee", "hello@lumen.example"), issued: 0, due: 14, lines: [
                Line(text: "Label illustration", quantity: 1, price: 680, rate: gst)
            ])

            let paid = invoice(
                "INV-0040",
                for: client("Okafor Legal", "office@okafor.example"),
                issued: -30,
                due: -16,
                lines: [
                    Line(text: "Website refresh", quantity: 1, price: 3150, rate: gst)
                ],
            )
            try paid.markSent(at: days(-30), settings: profile)
            try paid.markPaid(on: days(-15))

            let sent = invoice(
                "INV-0039",
                for: client("Bright Path Co.", "finance@brightpath.example"),
                issued: -7,
                due: 7,
                lines: [
                    Line(text: "Campaign design", quantity: 1, price: 4850, rate: gst)
                ],
            )
            try sent.markSent(at: days(-7), settings: profile)

            let void = invoice(
                "INV-0038",
                for: harbor,
                issued: -40,
                due: -26,
                lines: [Line(text: "Poster, cancelled", quantity: 1, price: 450, rate: gst)],
            )
            try void.markSent(at: days(-40), settings: profile)
            try void.void(at: days(-38))

            try context.save()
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
