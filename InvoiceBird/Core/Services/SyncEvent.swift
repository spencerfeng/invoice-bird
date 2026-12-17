import CloudKit
import CoreData
import Foundation

/// One of iCloud sync's own events (setting up, uploading, downloading): posted once when it starts and again,
/// with the same id, when it ends.
struct SyncEvent: Equatable {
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

    let id: UUID
    let kind: Kind
    /// Nil while it's running.
    let endDate: Date?
    let succeeded: Bool
    /// It failed because the person's iCloud storage is full.
    var iCloudFull = false
    /// Why it failed, for the Debug log.
    var error: String?

    /// The event in a Core Data sync notification, or nil if it carries none.
    init?(_ notification: Notification) {
        guard
            let event = notification.userInfo?[NSPersistentCloudKitContainer.eventNotificationUserInfoKey]
            as? NSPersistentCloudKitContainer.Event,
            let kind = Kind(event.type)
        else { return nil }
        self.init(
            id: event.identifier,
            kind: kind,
            endDate: event.endDate,
            succeeded: event.succeeded,
            iCloudFull: Self.isICloudFull(event.error),
            error: event.error?.localizedDescription,
        )
    }

    init(
        id: UUID,
        kind: Kind,
        endDate: Date?,
        succeeded: Bool,
        iCloudFull: Bool = false,
        error: String? = nil,
    ) {
        self.id = id
        self.kind = kind
        self.endDate = endDate
        self.succeeded = succeeded
        self.iCloudFull = iCloudFull
        self.error = error
    }

    /// CloudKit said the iCloud storage is full: for the whole request, for any record in a batch, or under the
    /// error Core Data wraps it in.
    static func isICloudFull(_ error: any Error?) -> Bool {
        guard let error else { return false }
        let nsError = error as NSError
        if nsError.domain == CKError.errorDomain {
            if nsError.code == CKError.Code.quotaExceeded.rawValue {
                return true
            }
            if let partial = nsError.userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: any Error] {
                return partial.values.contains { isICloudFull($0) }
            }
        }
        return isICloudFull(nsError.userInfo[NSUnderlyingErrorKey] as? any Error)
    }
}

/// What Settings and You're Premium say about iCloud sync.
enum SyncStatus: Equatable {
    /// The iCloud sync switch is off.
    case off
    case notSignedIn
    /// iCloud is restricted or can't be reached.
    case unavailable
    case full
    /// The last attempt failed for another reason; sync tries again by itself.
    case failed
    /// On, and nothing has happened yet.
    case waiting
    /// The first upload: nothing has synced yet.
    case uploading
    case syncing
    case synced(Date)
}

extension SyncStatus {
    /// The line under iCloud sync: "Synced just now", "iCloud is full · Saved on this iPhone". You're Premium
    /// (`saysOn`) puts "On · " before it while sync is working.
    func line(now: Date, locale: Locale = .current, saysOn: Bool = false) -> String {
        let line = switch self {
        case .off: String(localized: "Off · Saved on this iPhone")
        case .notSignedIn: String(localized: "Not signed in to iCloud · Saved on this iPhone")
        case .unavailable: String(localized: "iCloud isn't available · Saved on this iPhone")
        case .full: String(localized: "iCloud is full · Saved on this iPhone")
        case .failed: String(localized: "Couldn't sync just now · Trying again")
        case .waiting: String(localized: "Waiting to sync")
        case .uploading: String(localized: "Uploading your invoices and clients…")
        case .syncing: String(localized: "Syncing…")
        case let .synced(date): Self.synced(date, now: now, locale: locale)
        }
        return saysOn && isWorking ? String(localized: "On · \(line)") : line
    }

    /// Syncing, or about to: not stopped for a reason.
    private var isWorking: Bool {
        switch self {
        case .waiting, .uploading, .syncing, .synced: true
        case .off, .notSignedIn, .unavailable, .full, .failed: false
        }
    }

    private static func synced(_ date: Date, now: Date, locale: Locale) -> String {
        guard now.timeIntervalSince(date) >= 60 else { return String(localized: "Synced just now") }
        let formatter = RelativeDateTimeFormatter()
        formatter.locale = locale
        formatter.unitsStyle = .full
        let ago = formatter.localizedString(for: date, relativeTo: now)
        return String(localized: "Synced \(ago)")
    }
}
