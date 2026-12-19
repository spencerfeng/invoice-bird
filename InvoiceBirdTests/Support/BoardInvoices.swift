import Foundation
@testable import Invoice_Bird
import SwiftData
import Testing

/// The board's five invoices on 30 Dec 2026: sent, overdue (due 21 Dec), draft, paid and void.
@MainActor
func boardInvoices(in store: ModelContainer) -> [Invoice] {
    func invoice(_ number: String, _ client: String, issued: Date, due: Date, price: Decimal) -> Invoice {
        let invoice = Invoice(number: number, currencyCode: "AUD", issueDate: issued, dueDate: due)
        store.mainContext.insert(invoice)
        let owner = Client(name: client)
        store.mainContext.insert(owner)
        invoice.client = owner
        invoice.addLine(LineItem(itemDescription: "Work", quantity: 1, unitPrice: price, taxRate: nil))
        invoice.updatedAt = issued
        return invoice
    }
    let sent = invoice("INV-0042", "Northwind Studio", issued: day(2026, 12, 20), due: day(2027, 1, 3), price: 2580)
    sent.sentAt = day(2026, 12, 20)
    let overdue = invoice(
        "INV-0041",
        "Harbor & Pine",
        issued: day(2026, 12, 7),
        due: day(2026, 12, 21),
        price: 1200,
    )
    overdue.sentAt = day(2026, 12, 7)
    let draft = invoice("INV-0043", "Lumen Coffee", issued: day(2026, 12, 30), due: day(2027, 1, 13), price: 680)
    draft.updatedAt = day(2026, 12, 30)
    let paid = invoice("INV-0040", "Okafor Legal", issued: day(2026, 11, 14), due: day(2026, 11, 28), price: 3150)
    paid.sentAt = day(2026, 11, 14)
    paid.paidAt = day(2026, 11, 28)
    let void = invoice("INV-0038", "Bright Path Co.", issued: day(2026, 11, 1), due: day(2026, 11, 15), price: 450)
    void.sentAt = day(2026, 11, 1)
    void.voidedAt = day(2026, 11, 2)
    return [sent, overdue, draft, paid, void]
}
