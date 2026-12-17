import SwiftUI

/// The line under iCloud sync ("Synced just now", "iCloud is full · Saved on this iPhone"), kept current each
/// minute.
struct SyncStatusText: View {
    let sync: ICloudSync
    /// You're Premium starts it with "On · " while syncing.
    var saysOn = false

    var body: some View {
        TimelineView(.everyMinute) { context in
            Text(verbatim: sync.status.line(now: context.date, saysOn: saysOn))
        }
    }
}
