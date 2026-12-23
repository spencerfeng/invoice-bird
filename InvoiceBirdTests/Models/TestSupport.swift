import Foundation
@testable import Invoice_Bird
import InvoiceKit
import SwiftData
import Testing

let sydney: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Australia/Sydney") ?? .gmt
    return calendar
}()

/// Midday on a day in Sydney, e.g. `day(2026, 12, 21)`. A day that doesn't exist fails the current test.
func day(_ year: Int, _ month: Int, _ day: Int, sourceLocation: SourceLocation = #_sourceLocation) -> Date {
    guard let date = sydney.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) else {
        Issue.record("Not a day: \(year)-\(month)-\(day)", sourceLocation: sourceLocation)
        return .distantPast
    }
    return date
}

/// An AUD draft issued 7 Dec 2026 and due 21 Dec 2026, inserted into `store`.
@MainActor
func sampleInvoice(_ number: String = "INV-0042", in store: ModelContainer) -> Invoice {
    let invoice = Invoice(number: number, currencyCode: "AUD", issueDate: day(2026, 12, 7), dueDate: day(2026, 12, 21))
    store.mainContext.insert(invoice)
    return invoice
}

/// A saved item inserted into `store`.
@MainActor
@discardableResult
func savedItem(
    _ name: String = "",
    description: String = "",
    _ price: Decimal,
    _ mode: AmountsAre = .exclusive,
    rate: TaxRate? = nil,
    on created: Date = day(2026, 12, 1),
    in store: ModelContainer,
) -> SavedItem {
    let item = SavedItem(
        name: name,
        itemDescription: description,
        unitPrice: price,
        amountsAre: mode,
        taxRate: rate,
        createdAt: created,
    )
    store.mainContext.insert(item)
    return item
}

/// An empty in-memory store. Keep the container alive for the whole test: a context whose container was freed crashes
/// on first use.
@MainActor
func emptyStore() throws -> ModelContainer {
    try AppModelContainer.inMemory()
}

/// A real on-disk store in a fresh temporary folder, for checking what survives a save. Never synced.
@MainActor
func diskStore() throws -> ModelContainer {
    let folder = URL.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let configuration = ModelConfiguration(
        schema: AppModelContainer.schema,
        url: folder.appending(path: "Test.store"),
        cloudKitDatabase: .none,
    )
    return try ModelContainer(
        for: AppModelContainer.schema,
        migrationPlan: InvoiceBirdMigrationPlan.self,
        configurations: configuration,
    )
}

/// Exact decimals from text; bad text fails the current test.
func dec(_ text: String, sourceLocation: SourceLocation = #_sourceLocation) -> Decimal {
    guard let value = Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) else {
        Issue.record("Not a decimal: \(text)", sourceLocation: sourceLocation)
        return 0
    }
    return value
}

/// Waits (up to a second) for something that happens on another task.
@MainActor
func waitUntil(_ condition: () -> Bool, sourceLocation: SourceLocation = #_sourceLocation) async {
    for _ in 0 ..< 100 where !condition() {
        try? await Task.sleep(for: .milliseconds(10))
    }
    #expect(condition(), "timed out", sourceLocation: sourceLocation)
}

/// The iCloud account, as the test sets it.
@MainActor
final class FakeICloudAccount: ICloudAccount {
    var status = ICloudAccountStatus.available
    private var continuation: AsyncStream<Void>.Continuation?

    func currentStatus() async -> ICloudAccountStatus {
        status
    }

    func changes() -> AsyncStream<Void> {
        let (stream, continuation) = AsyncStream<Void>.makeStream()
        self.continuation = continuation
        return stream
    }

    /// The person signed in or out.
    func change(to status: ICloudAccountStatus) {
        self.status = status
        continuation?.yield()
    }
}
