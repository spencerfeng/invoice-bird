import SwiftUI

/// Home's collected section (decided with Spencer, 2026-12-18; on Home since 2026-12-20): the chart for the last 12
/// months or a year, then its months to date, newest first. On the Duo's inner screen (board HomeRows, option A) the
/// chart is taller and the rows sit in two columns (`HomeLayout`).
struct CollectedSection: View {
    let card: CollectedCard
    /// Home's width, which decides whether By month's rows fit in two columns.
    let width: CGFloat
    @State private var period = CollectedCard.Period.lastTwelveMonths
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let months = card.months(for: card.available(period))
        let layout = HomeLayout(width: width, sizeClass: sizeClass, typeSize: typeSize)
        return VStack(spacing: 0) {
            Card(cornerRadius: 22) {
                CollectedChart(card: card, period: $period, chartHeight: layout.chartHeight)
                    .padding(Theme.rowPadding + 4)
            }
            // By month: hidden when the period has no payments, as the chart already says so.
            if !months.isEmpty {
                VStack(spacing: 0) {
                    SectionCaption(text: String(localized: "By month"))
                    Card {
                        switch layout.byMonth(count: months.count) {
                        case .oneColumn:
                            column(of: months)
                        case .twoColumns:
                            twoColumns(of: months)
                        }
                    }
                }
                .padding(.top, 24)
            }
        }
        // The year picked is no longer offered: back to the last 12 months, so the menu has it ticked.
        .onChange(of: card.periods) {
            period = card.available(period)
        }
    }

    /// Board HomeRows: newest months down the left, older down the right, a hairline between. VoiceOver reads left then
    /// right, so the order holds.
    private func twoColumns(of months: [CollectedCard.MonthRow]) -> some View {
        let columns = HomeLayout.columns(of: months)
        return HStack(alignment: .top, spacing: 0) {
            column(of: columns.left)
                .accessibilityElement(children: .contain)
                .accessibilitySortPriority(1)
            Theme.line
                .frame(width: 1)
                .frame(maxHeight: .infinity)
            column(of: columns.right)
                .accessibilityElement(children: .contain)
        }
        // The hairline takes the taller column's height.
        .fixedSize(horizontal: false, vertical: true)
        // Keeps the columns after the chart and heading for VoiceOver; without it the left column was read first.
        .accessibilityElement(children: .contain)
    }

    private func column(of months: [CollectedCard.MonthRow]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                if index > 0 {
                    CardDivider()
                }
                MonthRowView(month: month)
            }
        }
        .frame(maxWidth: .infinity, alignment: .top)
    }
}

/// A by-month row, the same in a list or columns: the month, "so far" for this one, and the amount, grey when zero.
private struct MonthRowView: View {
    let month: CollectedCard.MonthRow

    var body: some View {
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
