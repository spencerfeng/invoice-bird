import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData

/// The board's invoice, shared by the PDF and sending tests.
@MainActor
enum PDFFixtures {
    static let australia = Locale(identifier: "en_AU")

    /// The board's Australian invoice: Northwind Studio, a GST 10% line and a GST free line, exclusive of tax.
    static func boardInvoice(in store: ModelContainer) -> (Invoice, BusinessProfile) {
        let profile = BusinessProfile(name: "Feng Design Studio")
        profile.countryCode = "AU"
        profile.currencyCode = "AUD"
        profile.email = "hello@fengdesign.com.au"
        profile.taxID = "12 345 678 901"
        profile.address = PostalAddress(
            street: "12 King St",
            city: "Sydney",
            state: "NSW",
            postcode: "2000",
            countryCode: "AU",
        )
        profile.paymentDetails = "BSB 062-000, Acc 1234 5678"
        store.mainContext.insert(profile)
        let gst = TaxRate(name: "GST", percent: 10)
        let free = TaxRate(name: "GST free", percent: 0)
        let client = Client(name: "Northwind Studio")
        client.email = "billing@northwind.example"
        client.address = PostalAddress(
            street: "12 Harbour Street",
            city: "Surry Hills",
            state: "NSW",
            postcode: "2010",
            countryCode: "AU",
        )
        [gst, free].forEach(store.mainContext.insert)
        store.mainContext.insert(client)
        let invoice = sampleInvoice(in: store) // INV-0042, 7 Dec to 21 Dec 2026
        invoice.client = client
        invoice.notes = "Thanks for your business. Payment by bank transfer."
        invoice.addLine(LineItem(itemDescription: "Brand identity design", quantity: 1, unitPrice: 1800, taxRate: gst))
        invoice.addLine(LineItem(
            itemDescription: "Website design, per page",
            quantity: 4,
            unitPrice: 150,
            taxRate: free,
        ))
        return (invoice, profile)
    }
}
