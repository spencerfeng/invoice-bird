@testable import InvoiceKit
import Testing

struct ClientBalanceTests {
    @Test func `a client owes what's on their sent and overdue invoices, not drafts, paid or void`() {
        let balance = ClientBalance([
            .init(status: .sent, total: aud("1000")),
            .init(status: .overdue, total: aud("200")),
            .init(status: .draft, total: aud("50")),
            .init(status: .paid, total: aud("400")),
            .init(status: .void, total: aud("300")),
        ])
        #expect(balance.owed == [aud("1200")])
    }

    @Test func `amounts in different currencies are kept apart, in currency order`() {
        let balance = ClientBalance([
            .init(status: .sent, total: gbp("300")),
            .init(status: .sent, total: aud("100")),
            .init(status: .overdue, total: gbp("20")),
        ])
        #expect(balance.owed == [aud("100"), gbp("320")])
    }

    @Test func `a client with nothing unpaid owes nothing`() {
        #expect(ClientBalance([.init(status: .paid, total: aud("400"))]).owed.isEmpty)
        #expect(ClientBalance([]).owed.isEmpty)
    }

    @Test func `the amount's tone: overdue beats owed, and nothing owed is settled`() {
        let overdue = ClientBalance([.init(status: .sent, total: aud("10")), .init(status: .overdue, total: aud("5"))])
        #expect(overdue.tone == .overdue)
        #expect(ClientBalance([.init(status: .sent, total: aud("10"))]).tone == .owed)
        #expect(ClientBalance([.init(status: .draft, total: aud("10"))]).tone == .settled)
        #expect(ClientBalance([]).tone == .settled)
    }

    @Test func `the count says what matters most: overdue, then all drafts, then every invoice but void`() {
        let paid = ClientBalance.Entry(status: .paid, total: aud("1"))
        let draft = ClientBalance.Entry(status: .draft, total: aud("1"))
        let overdue = ClientBalance.Entry(status: .overdue, total: aud("1"))
        let void = ClientBalance.Entry(status: .void, total: aud("1"))

        #expect(ClientBalance([paid, overdue, overdue]).count == .overdue(2))
        #expect(ClientBalance([draft, void]).count == .drafts(1))
        #expect(ClientBalance([paid, draft, paid, void]).count == .invoices(3))
        #expect(ClientBalance([void]).count == .none)
        #expect(ClientBalance([]).count == .none)
    }
}
