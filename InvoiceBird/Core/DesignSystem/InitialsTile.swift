import SwiftUI

/// A client's initials in a rounded tile (boards Clients, InvoiceEditor): accent on the field grey, growing with
/// the text size. Decoration only: the name beside it is what VoiceOver reads.
struct InitialsTile: View {
    let initials: String
    @ScaledMetric(relativeTo: .subheadline) private var size: CGFloat = 40

    /// `size` at the default text size: 40 pt in client rows, 38 pt on Bill to.
    init(_ initials: String, size: CGFloat = 40) {
        self.initials = initials
        _size = ScaledMetric(wrappedValue: size, relativeTo: .subheadline)
    }

    var body: some View {
        Text(verbatim: initials)
            .font(.subheadline.bold())
            .foregroundStyle(Theme.accent)
            .frame(width: size, height: size)
            .background(Theme.field, in: .rect(cornerRadius: 12))
            .accessibilityHidden(true)
    }
}
