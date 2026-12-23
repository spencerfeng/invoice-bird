#if DEBUG
    import CoreData
    import Foundation
    import os
    import SwiftData

    extension AppModelContainer {
        /// Debug builds' `-InitializeCloudKitSchema YES`: writes every record type and field to CloudKit's development
        /// environment before the store opens, ready to deploy.
        ///
        /// Using the app isn't enough: CloudKit adds a field only when a record uploads with a value there, so a field
        /// always empty in testing is missing from Production and a user's first upload with it fails. Run after any
        /// model change, check with `xcrun cktool export-schema`, then deploy. Needs iCloud; never in Release.
        ///
        /// Runs in the background, since on the main thread the launch watchdog kills it. Keep the app open until the
        /// log says done.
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
                guard let model = NSManagedObjectModel.makeManagedObjectModel(for: SchemaV3.models) else {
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
