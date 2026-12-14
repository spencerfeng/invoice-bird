import SwiftUI

/// Mark paid's question (DESIGN.md, Invoice status): the date the money arrived, today by default, never
/// before the invoice was sent.
struct MarkPaidSheet: View {
    let sentAt: Date?
    let onConfirm: (Date) -> Void
    @State private var date = Date.now
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DatePicker(
                "Date paid",
                selection: $date,
                // From the day it was sent (or now, if a clock put that in the future) up to today.
                in: min(sentAt ?? .distantPast, .now) ... Date.now,
                displayedComponents: .date,
            )
            .datePickerStyle(.graphical)
            .padding(.horizontal)
            .frame(maxHeight: .infinity, alignment: .top)
            .background(Theme.background)
            .navigationTitle("Date paid")
            .navigationBarTitleDisplayMode(.inline)
            .sheetActions(confirmTitle: "Mark paid", canConfirm: true) {
                dismiss()
            } onConfirm: {
                onConfirm(date)
                dismiss()
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#if DEBUG
    #Preview("Date paid") {
        MarkPaidSheet(sentAt: .now.addingTimeInterval(-14 * 86400)) { _ in }
    }

    #Preview("Date paid, dark") {
        MarkPaidSheet(sentAt: .now.addingTimeInterval(-14 * 86400)) { _ in }
            .preferredColorScheme(.dark)
    }
#endif
