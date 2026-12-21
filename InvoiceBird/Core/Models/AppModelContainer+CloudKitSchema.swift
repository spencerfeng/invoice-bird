#if DEBUG
    import CoreData
    import Foundation
    import os
    import SwiftData

    extension AppModelContainer {
        /// Debug builds' `-InitializeCloudKitSchema YES`: before the store opens, write every record type and every
        /// field of the model to CloudKit's development environment, ready to deploy to Production.
        ///
        /// Using the app is not enough: CloudKit only adds a field when a record is uploaded with a value in it, so an
        /// optional property that was always empty in testing never reaches the schema, and once Production is
        /// deployed without it, a user's first upload with a value there fails. Run it after any model change, check
        /// with `xcrun cktool export-schema`, then deploy. Needs iCloud signed in; never in Release.
        ///
        /// It talks to CloudKit for a while, so it runs in the background: on the main thread iOS's launch watchdog
        /// kills the app before it finishes. Leave the app open until the log says it's done.
        static func initializeCloudKitSchemaIfAsked(in defaults: UserDefaults = .standard) {
            guard defaults.bool(forKey: "InitializeCloudKitSchema") else { return }
            Task.detached(priority: .utility) { initializeCloudKitSchema() }
        }

        private nonisolated static func initializeCloudKitSchema() {
            let log = Logger(subsystem: "com.spencerfeng.invoicebird", category: "CloudKitSchema")
            // A throwaway store, so the app's own store and its sync history are never touched.
            let folder = URL.temporaryDirectory.appending(path: "CloudKitSchema-\(UUID().uuidString)")
            defer { try? FileManager.default.removeItem(at: folder) }
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                guard let model = NSManagedObjectModel.makeManagedObjectModel(for: SchemaV1.models) else {
                    log.error("CloudKit schema: couldn't build the managed object model")
                    return
                }
                let description = NSPersistentStoreDescription(url: folder.appending(path: "Schema.store"))
                description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(
                    containerIdentifier: cloudKitContainerID
                )
                description.shouldAddStoreAsynchronously = false
                let container = NSPersistentCloudKitContainer(name: "CloudKitSchema", managedObjectModel: model)
                container.persistentStoreDescriptions = [description]
                var loadError: Error?
                container.loadPersistentStores { _, error in loadError = error }
                if let loadError {
                    throw loadError
                }
                try container.initializeCloudKitSchema()
                for store in container.persistentStoreCoordinator.persistentStores {
                    try container.persistentStoreCoordinator.remove(store)
                }
                log.notice("CloudKit schema: initialized in the development environment")
            } catch {
                log.error("CloudKit schema: failed: \(error, privacy: .public)")
            }
        }
    }
#endif
