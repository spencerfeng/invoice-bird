import Charts
import SwiftUI

/// The top of the Collected screen (board Invoices' chart, moved there with Spencer, 2026-12-18): "Collected", the
/// headline for the 12 months showing and their range, "This month" in the corner, and a bar a month. The chart
/// scrolls back over 24+ months and snaps to whole months; the headline follows what's showing. This month's bar is
/// faded and labelled in bold.
struct CollectedChart: View {
    let card: CollectedCard
    /// The first month showing (the chart's leading edge).
    @State private var scrollStart: Date
    /// Set once the chart has been moved to the newest months on first showing.
    @State private var hasPositioned = false
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 34

    init(card: CollectedCard) {
        self.card = card
        _scrollStart = State(initialValue: card.latestWindowStart)
    }

    /// The last bar showing: the headline's window ends there.
    private var lastShown: Int {
        card.lastShown(scrolledTo: scrollStart)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Collected")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                Spacer()
                HStack(spacing: 4) {
                    Text("This month").foregroundStyle(Theme.secondaryText)
                    Text(verbatim: card.thisMonth).foregroundStyle(Theme.accent)
                }
                .font(.footnote.weight(.semibold))
                .accessibilityElement(children: .combine)
            }
            Text(verbatim: card.headline(endingWith: lastShown))
                .font(.system(size: headlineSize, weight: .bold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(verbatim: card.range(endingWith: lastShown))
                .font(.footnote)
                .foregroundStyle(Theme.secondaryText)
            // Twelve month labels only fit across the card up to xLarge text, so the chart stops growing there,
            // as Apple's charts do; the headline, dates and tiles keep growing.
            MonthBars(card: card, scrollStart: $scrollStart, lastShown: lastShown)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.top, 10)
            if let note = card.otherCurrenciesNote {
                Text(verbatim: note)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.top, 4)
            }
        }
        .animation(.easeOut(duration: 0.2), value: lastShown)
        // Pushed with the navigation's animation, the chart ignores its starting position and opens on the
        // oldest months while the headline names the newest. Setting it again once on screen moves it there; a
        // second later than the 1st, as the same date wouldn't count as a change (the nearest month is the same).
        // Only the first time: coming back to the screen keeps where the user had scrolled.
        .task {
            guard !hasPositioned else { return }
            hasPositioned = true
            await Task.yield()
            scrollStart = card.latestWindowStart.addingTimeInterval(1)
        }
        // A new month has started: move on with it, unless the user had scrolled back.
        .onChange(of: card.latestWindowStart) { previous, latest in
            // Within a day of the old start counts as there: the chart may stop a little either side of the 1st.
            if abs(scrollStart.timeIntervalSince(previous)) < 24 * 3600 {
                scrollStart = latest
            }
        }
    }
}

/// The bars, a month each, with their labels: scrolls, snaps to the 1st, and shows the empty title when the
/// months showing have nothing in.
private struct MonthBars: View {
    let card: CollectedCard
    @Binding var scrollStart: Date
    let lastShown: Int
    /// The bars and their two lines of month labels, taller with larger text.
    @ScaledMetric(relativeTo: .caption2) private var chartHeight: CGFloat = 104
    /// Lifts the empty title above the stubs and month labels.
    @ScaledMetric(relativeTo: .caption2) private var labelsHeight: CGFloat = 44

    var body: some View {
        Chart(card.bars) { bar in
            if bar.amount > 0 {
                BarMark(
                    x: .value("Month", bar.start, unit: .month),
                    y: .value("Collected", bar.amount),
                    width: .ratio(0.62),
                )
                .foregroundStyle(Theme.accent.opacity(bar.isCurrent ? 0.4 : 1))
                .clipShape(.rect(cornerRadius: 3))
                .accessibilityLabel(Text(verbatim: bar.spokenMonth))
                .accessibilityValue(Text(verbatim: bar.spokenAmount))
            } else {
                // A month with nothing in: a faint stub on the baseline, so the row of months still reads.
                BarMark(
                    x: .value("Month", bar.start, unit: .month),
                    yStart: .value("Collected", 0),
                    yEnd: .value("Collected", stubHeight),
                    width: .ratio(0.62),
                )
                .foregroundStyle(Theme.line)
                .clipShape(.rect(cornerRadius: 2))
                .accessibilityLabel(Text(verbatim: bar.spokenMonth))
                .accessibilityValue(Text(verbatim: bar.spokenAmount))
            }
        }
        .chartYScale(domain: 0 ... tallest)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: card.bars.map(\.start)) { value in
                if let date = value.as(Date.self), let bar = card.bars.first(where: { $0.start == date }) {
                    AxisValueLabel(centered: true) {
                        VStack(spacing: 0) {
                            Text(verbatim: bar.label)
                                .fontWeight(bar.isCurrent ? .bold : .regular)
                                .foregroundStyle(bar.isCurrent ? Color.primary : Theme.secondaryText)
                            Text(verbatim: bar.year ?? " ")
                                .foregroundStyle(Theme.secondaryText)
                        }
                        .font(.caption2)
                    }
                }
            }
        }
        .chartScrollableAxes(.horizontal)
        .chartXVisibleDomain(length: CollectedCard.visibleLength)
        .chartScrollPosition(x: $scrollStart)
        .chartScrollTargetBehavior(.valueAligned(matching: DateComponents(day: 1)))
        .frame(height: chartHeight)
        .overlay {
            // Over the months showing (the scrolling plot is wider), above the stubs and month labels.
            // A placeholder, not data: a short grey title over the flat stubs, as Health does.
            if let note = card.emptyNote(endingWith: lastShown) {
                Text(verbatim: note)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Theme.secondaryText.opacity(0.8))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)
                    .padding(.bottom, labelsHeight)
                    .allowsHitTesting(false)
            }
        }
        .accessibilityLabel(Text("Collected each month"))
    }

    /// The top of the y scale: the biggest month, or 1 when nothing's been collected.
    private var tallest: Double {
        max(card.bars.map(\.amount).max() ?? 0, 1)
    }

    /// About 4pt of the chart's height.
    private var stubHeight: Double {
        tallest * 0.04
    }
}
