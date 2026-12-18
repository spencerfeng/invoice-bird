import SwiftData
import SwiftUI

/// Collected (decided with Spencer, 2026-12-18): the full chart, which scrolls back over every month and snaps to
/// whole months, then each month's total, newest first.
struct CollectedView: View {
    let card: CollectedCard

    var body: some View {
        let months = card.months
        return ScrollView {
            VStack(spacing: 0) {
                Card(cornerRadius: 22) {
                    CollectedChart(card: card)
                        .padding(Theme.rowPadding + 4)
                }
                if !months.isEmpty {
                    list(of: months)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .background(Theme.background)
        .navigationTitle("Collected")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// By month: hidden until anything is paid, as the chart already says "No payments yet".
    private func list(of months: [CollectedCard.MonthRow]) -> some View {
        VStack(spacing: 0) {
            SectionCaption(text: String(localized: "By month"))
            Card {
                ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                    if index > 0 {
                        CardDivider()
                    }
                    CardRow {
                        Text(verbatim: month.name)
                        if month.isCurrent {
                            Text("so far").foregroundStyle(Theme.secondaryText)
                        }
                        Spacer()
                        Text(verbatim: month.amount)
                            .fontWeight(.semibold)
                            .fontDesign(.rounded)
                            .monospacedDigit()
                            .foregroundStyle(month.hasPayments ? Color.primary : Theme.secondaryText)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
        .padding(.top, 24)
    }
}

#if DEBUG
    private struct CollectedPreview: View {
        @Query private var invoices: [Invoice]

        var body: some View {
            NavigationStack {
                if let card = CollectedCard(invoices: invoices, currencyCode: "AUD", today: .now, calendar: .current) {
                    CollectedView(card: card)
                }
            }
        }
    }

    #Preview("Collected") {
        CollectedPreview()
            .modelContainer(AppModelContainer.preview)
    }

    #Preview("Collected, dark") {
        CollectedPreview()
            .modelContainer(AppModelContainer.preview)
            .preferredColorScheme(.dark)
    }
#endif
