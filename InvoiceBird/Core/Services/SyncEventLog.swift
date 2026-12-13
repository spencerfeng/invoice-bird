import CoreData
import Foundation
import os

/// Logs Core Data's iCloud sync events in Debug builds, so a device run shows whether setup, export and
/// import succeeded. SwiftData syncs through `NSPersistentCloudKitContainer`, which posts these events.
enum SyncEventLog {
    enum Kind {
        case setup
        case export
        case `import`

        init?(_ type: NSPersistentCloudKitContainer.EventType) {
            switch type {
            case .setup: self = .setup
            case .export: self = .export
            case .import: self = .import
            @unknown default: return nil
            }
        }

        var name: String {
            switch self {
            case .setup: "setup"
            case .export: "export"
            case .import: "import"
            }
        }
    }

    /// The line to log for an event, or nil while it is still running.
    static func message(kind: Kind, finished: Bool, succeeded: Bool, error: String?) -> String? {
        guard finished else { return nil }
        if succeeded {
            return "iCloud sync: \(kind.name) succeeded"
        }
        return "iCloud sync: \(kind.name) failed: \(error ?? "unknown error")"
    }

    private static let logger = Logger(subsystem: "com.spencerfeng.invoicebird", category: "sync")

    /// The line for a Core Data sync notification, or nil if it carries no finished event.
    static func line(for notification: Notification) -> String? {
        guard
            let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
            as? NSPersistentCloudKitContainer.Event,
            let kind = Kind(event.type)
        else { return nil }
        return message(
            kind: kind,
            finished: event.endDate != nil,
            succeeded: event.succeeded,
            error: event.error?.localizedDescription,
        )
    }

    /// Starts logging every finished sync event to the console and the unified log.
    static func start() {
        NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification,
            object: nil,
            queue: .main,
        ) { notification in
            guard let line = line(for: notification) else { return }
            logger.log("\(line, privacy: .public)")
            print(line)
        }
    }
}
