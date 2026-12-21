import SwiftUI

/// The status line under iCloud sync, refreshed each minute.
struct SyncStatusText: View {
    let sync: ICloudSync
    /// The Premium thanks screen prefixes it with "On · " while syncing.
    var saysOn = false

    var body: some View {
        TimelineView(.everyMinute) { context in
            Text(verbatim: sync.status.line(now: context.date, saysOn: saysOn))
        }
    }
}
