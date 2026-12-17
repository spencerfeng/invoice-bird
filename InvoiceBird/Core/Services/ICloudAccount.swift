import CloudKit
import Foundation

/// Whether this iPhone can sync with iCloud now.
enum ICloudAccountStatus: Equatable {
    case available
    /// Not signed in to iCloud, or iCloud turned off for the app.
    case noAccount
    /// Parental controls or a device profile keep iCloud off.
    case restricted
    /// iCloud can't be reached or asked just now.
    case unavailable
}

/// The iPhone's iCloud account: its status, and word when it changes (signed in or out).
@MainActor
protocol ICloudAccount: AnyObject {
    func currentStatus() async -> ICloudAccountStatus
    /// Subscribed when called, so a change soon after isn't missed.
    func changes() -> AsyncStream<Void>
}

/// The real account, asked through the app's CloudKit container.
@MainActor
final class CloudKitAccount: ICloudAccount {
    private let container: CKContainer

    init(containerID: String = AppModelContainer.cloudKitContainerID) {
        container = CKContainer(identifier: containerID)
    }

    func currentStatus() async -> ICloudAccountStatus {
        guard let status = try? await container.accountStatus() else { return .unavailable }
        return switch status {
        case .available: .available
        case .noAccount: .noAccount
        case .restricted: .restricted
        case .couldNotDetermine, .temporarilyUnavailable: .unavailable
        @unknown default: .unavailable
        }
    }

    func changes() -> AsyncStream<Void> {
        let changes = NotificationCenter.default.notifications(named: .CKAccountChanged)
        return AsyncStream { continuation in
            let task = Task {
                for await _ in changes {
                    continuation.yield()
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
