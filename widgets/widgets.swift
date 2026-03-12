import WidgetKit
import SwiftUI
import SwiftData

struct RollupWidgetEntry: TimelineEntry {
    let date: Date
    let monthText: String
    let weekText: String
    let dayText: String
}

struct RollupTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> RollupWidgetEntry {
        RollupWidgetEntry(date: .now, monthText: "GH₵ 0", weekText: "GH₵ 0", dayText: "GH₵ 0")
    }

    func getSnapshot(in context: Context, completion: @escaping (RollupWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<RollupWidgetEntry>) -> Void) {
        let entry = loadEntry()
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: .now) ?? .now.addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }

    private func loadEntry() -> RollupWidgetEntry {
        do {
            let container = try RollupPersistence.makeModelContainer(enableCloudKit: RollupConfig.enableCloudKit)
            let context = ModelContext(container)

            // Settings (for currency + week/month modes)
            let settings = (try? context.fetch(FetchDescriptor<AppSettings>()).first) ?? AppSettings()

            let currency = settings.preferredCurrency
            let weekMode = settings.weekCalculationMode
            let monthMode = settings.monthCalculationMode

            let dayTotal = sumDebits(context: context, period: .day, weekMode: weekMode, monthMode: monthMode)
            let weekTotal = sumDebits(context: context, period: .week, weekMode: weekMode, monthMode: monthMode)
            let monthTotal = sumDebits(context: context, period: .month, weekMode: weekMode, monthMode: monthMode)

            return RollupWidgetEntry(
                date: .now,
                monthText: CurrencyFormatting.formatCompact(amount: monthTotal, currency: currency),
                weekText: CurrencyFormatting.formatCompact(amount: weekTotal, currency: currency),
                dayText: CurrencyFormatting.formatCompact(amount: dayTotal, currency: currency)
            )
        } catch {
            return RollupWidgetEntry(date: .now, monthText: "GH₵ 0", weekText: "GH₵ 0", dayText: "GH₵ 0")
        }
    }

    private func sumDebits(
        context: ModelContext,
        period: Period,
        weekMode: WeekMode,
        monthMode: MonthMode
    ) -> Decimal {
        let range = dateRange(for: period, anchor: Date(), weekMode: weekMode, monthMode: monthMode)
        let start = range.start
        let end = range.end

        let predicate = #Predicate<Transaction> { tx in
            tx.occurredAt >= start && tx.occurredAt <= end
        }

        var descriptor = FetchDescriptor<Transaction>(predicate: predicate)
        descriptor.sortBy = [SortDescriptor(\.occurredAt, order: .reverse)]

        let list = (try? context.fetch(descriptor)) ?? []

        var total: Decimal = 0
        for t in list where t.direction == .debit {
            total += t.outflowTotal
        }
        return total
    }

    private func dateRange(
        for period: Period,
        anchor: Date,
        weekMode: WeekMode,
        monthMode: MonthMode
    ) -> (start: Date, end: Date) {
        switch period {
        case .day:
            return DateMath.dayRange(containing: anchor)
        case .week:
            switch weekMode {
            case .rolling7Days:
                return DateMath.rollingDaysRange(endingAt: anchor, days: 7)
            case .fixedMonSun:
                return DateMath.weekRangeMonSun(containing: anchor)
            }
        case .month:
            switch monthMode {
            case .rolling30Days:
                return DateMath.rollingDaysRange(endingAt: anchor, days: 30)
            case .calendarMonth:
                return DateMath.monthRange(containing: anchor)
            }
        }
    }
}

struct RollupWidgetView: View {
    let entry: RollupWidgetEntry
    
    var body: some View {
        VStack {
            Spacer(minLength: 0)
            
            VStack(alignment: .leading, spacing: 12) {
                BigLine(text: entry.monthText, suffix: "m", style: .primary)
                BigLine(text: entry.weekText, suffix: "w", style: .secondary)
                BigLine(text: entry.dayText, suffix: "d", style: .secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            Spacer(minLength: 0)
        }
        .padding(0)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private struct BigLine: View {
        enum Style {
            case primary
            case secondary
        }
        
        let text: String
        let suffix: String
        let style: Style
        
        var body: some View {
            HStack(alignment: .firstTextBaseline, spacing: 0) {
                Text(text)
                    .font(style == .primary ? .system(size: 20, weight: .semibold) : .system(size: 18, weight: .semibold))
                    .opacity(style == .primary ? 1 : 0.45)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                
                Text(suffix)
                    .font(.system(size: style == .primary ? 14 : 12, weight: .semibold))
                    .opacity(style == .primary ? 0.9 : 0.35)
                
                Spacer(minLength: 0)
            }
        }
    }
}

struct RollupWidget: Widget {
    let kind = "rollup_widget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: RollupTimelineProvider()) { entry in
            if #available(iOS 17.0, *) {
                RollupWidgetView(entry: entry)
                    .containerBackground(.fill.tertiary, for: .widget)
            } else {
                RollupWidgetView(entry: entry)
                    .padding()
                    .background()
            }
        }
        .configurationDisplayName("Rollup Totals")
        .description("Month, week, and day totals at a glance.")
        .supportedFamilies([.systemSmall])
    }
}

#Preview(as: .systemSmall) {
    RollupWidget()
} timeline: {
    RollupWidgetEntry(date: .now, monthText: "GH₵ 2,495", weekText: "GH₵ 396", dayText: "GH₵ 27")
}
