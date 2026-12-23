import Foundation
import SwiftData

/// The app's SwiftData container. Free and Premium share one schema and store file; sync only mirrors it to private
/// iCloud, so switching never moves or loses data.
enum AppModelContainer {
    static let schema = Schema(versionedSchema: SchemaV2.self)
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

    /// The app's store. `sync: true` needs iCloud, so it's checked on a device rather than in unit tests.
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
