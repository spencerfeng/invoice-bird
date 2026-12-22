import Charts
import SwiftUI

/// The top of Home's collected card (decided with Spencer, 2026-12-18): the period picker, a this-month marker while
/// it's in range, the label over the total and range (added 2026-12-20), and twelve bars. This month's is faded with a
/// bold label; future months are fainter slots.
struct CollectedChart: View {
    let card: CollectedCard
    @Binding var period: CollectedCard.Period
    /// The bars' height at the default text size (`HomeLayout.chartHeight`).
    var chartHeight: CGFloat = HomeLayout.oneColumn.chartHeight
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 34
    @Environment(\.dynamicTypeSize) private var typeSize

    /// The this-month marker goes under the period at accessibility sizes, so neither is cut.
    private var periodRowLayout: AnyLayout {
        switch ListRowLayout(typeSize) {
        case .beside: AnyLayout(HStackLayout(alignment: .firstTextBaseline))
        case .stacked: AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
        }
    }

    var body: some View {
        let shown = card.available(period)
        return VStack(alignment: .leading, spacing: 4) {
            periodRowLayout {
                Menu {
                    Picker("Period", selection: $period) {
                        ForEach(card.periods, id: \.self) { period in
                            Text(verbatim: card.name(of: period)).tag(period)
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(verbatim: card.name(of: shown))
                            .multilineTextAlignment(.leading)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.accent)
                    .frame(minHeight: 44, alignment: .leading)
                    .contentShape(.rect)
                }
                .accessibilityLabel(Text("Period"))
                .accessibilityValue(Text(verbatim: card.name(of: shown)))
                if ListRowLayout(typeSize) == .beside {
                    Spacer()
                }
                if card.showsThisMonth(for: shown) {
                    HStack(spacing: 4) {
                        Text("This month").foregroundStyle(Theme.secondaryText)
                        Text(verbatim: card.thisMonth).foregroundStyle(Theme.accent)
                    }
                    .font(.footnote.weight(.semibold))
                    .accessibilityElement(children: .combine)
                }
            }
            // The label names the total; VoiceOver reads the three lines as one.
            VStack(alignment: .leading, spacing: 4) {
                Text("Collected")
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                Text(verbatim: card.headline(for: shown))
                    .font(.system(size: headlineSize, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(verbatim: card.range(for: shown))
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
            .padding(.top, 6)
            .accessibilityElement(children: .combine)
            // Twelve month labels fit only up to xLarge, so the chart stops growing there, as Apple's do; the rest
            // keeps growing.
            MonthBars(bars: card.bars(for: shown), emptyNote: card.emptyNote(for: shown), height: chartHeight)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .padding(.top, 10)
            if let note = card.otherCurrenciesNote {
                Text(verbatim: note)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .padding(.top, 4)
            }
        }
        .animation(.easeOut(duration: 0.2), value: shown)
    }
}

/// The twelve bars, a month each, with their labels, and the empty title over them when they have nothing in.
private struct MonthBars: View {
    let bars: [CollectedCard.Bar]
    let emptyNote: String?
    /// The bars and their two lines of month labels at the default text size.
    let height: CGFloat
    /// Makes the chart taller with larger text.
    @ScaledMetric(relativeTo: .caption2) private var scale: CGFloat = 1
    /// Lifts the empty title above the stubs and month labels.
    @ScaledMetric(relativeTo: .caption2) private var labelsHeight: CGFloat = 44

    var body: some View {
        Chart(bars) { bar in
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
                // An empty month is a faint stub so the row still reads; a future month is fainter and VoiceOver skips
                // it.
                BarMark(
                    x: .value("Month", bar.start, unit: .month),
                    yStart: .value("Collected", 0),
                    yEnd: .value("Collected", stubHeight),
                    width: .ratio(0.62),
                )
                .foregroundStyle(Theme.line.opacity(bar.isAhead ? 0.5 : 1))
                .clipShape(.rect(cornerRadius: 2))
                .accessibilityHidden(bar.isAhead)
                .accessibilityLabel(Text(verbatim: bar.spokenMonth))
                .accessibilityValue(Text(verbatim: bar.spokenAmount))
            }
        }
        .chartYScale(domain: 0 ... tallest)
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: bars.map(\.start)) { value in
                if let date = value.as(Date.self), let bar = bars.first(where: { $0.start == date }) {
                    AxisValueLabel(centered: true) {
                        VStack(spacing: 0) {
                            Text(verbatim: bar.label)
                                .fontWeight(bar.isCurrent ? .bold : .regular)
                                .foregroundStyle(
                                    bar.isCurrent ? Color.primary : Theme.secondaryText.opacity(bar.isAhead ? 0.5 : 1)
                                )
                            Text(verbatim: bar.year ?? " ")
                                .foregroundStyle(Theme.secondaryText)
                        }
                        .font(.caption2)
                    }
                }
            }
        }
        .frame(height: height * scale)
        .overlay {
            // A placeholder, not data: a short grey title over the flat stubs, as Health does.
            if let emptyNote {
                Text(verbatim: emptyNote)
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
        max(bars.map(\.amount).max() ?? 0, 1)
    }

    /// About 4pt of the chart's height.
    private var stubHeight: Double {
        tallest * 0.04
    }
}
