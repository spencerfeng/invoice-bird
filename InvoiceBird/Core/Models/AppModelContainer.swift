import Foundation
import SwiftData

/// Builds the app's SwiftData container.
///
/// Free and Premium users share one schema and one store file. Sync only changes whether that store is
/// mirrored to the user's private iCloud database, so turning it on or off never moves or loses data.
enum AppModelContainer {
    static let schema = Schema(versionedSchema: SchemaV1.self)
    static let cloudKitContainerID = "iCloud.com.spencerfeng.invoicebird"

    /// The on-device store, the same file whether or not it syncs.
    static let storeURL = URL.applicationSupportDirectory.appending(path: "InvoiceBird.store")

    static func configuration(sync: Bool) -> ModelConfiguration {
        ModelConfiguration(
            schema: schema,
            url: storeURL,
            cloudKitDatabase: sync ? .private(cloudKitContainerID) : .none,
        )
    }

    /// The app's store. Opening with `sync: true` needs a signed-in iCloud account, so it is checked by hand
    /// on a device (with the debug sync switch) rather than in unit tests.
    static func makeContainer(sync: Bool) throws -> ModelContainer {
        try ModelContainer(
            for: schema,
            migrationPlan: InvoiceBirdMigrationPlan.self,
            configurations: configuration(sync: sync),
        )
    }

    /// A store that lives only in memory, for tests and previews. Never synced.
    static func inMemory() throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return try ModelContainer(
            for: schema,
            migrationPlan: InvoiceBirdMigrationPlan.self,
            configurations: configuration,
        )
    }
}
