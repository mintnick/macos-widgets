import SwiftUI
import WidgetKit

struct USMarketWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "USMarket", provider: USMarketProvider()) { entry in
            USMarketView(date: entry.date, schedule: entry.schedule)
                .containerBackground(USMarketView.background, for: .widget)
        }
        .configurationDisplayName("美股时钟")
        .description("离下一次开盘或收盘还有多久，以及当天的交易进度。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct USMarketEntry: TimelineEntry {
    let date: Date
    let schedule: MarketSchedule
}

struct USMarketProvider: TimelineProvider {
    func placeholder(in context: Context) -> USMarketEntry {
        USMarketEntry(date: .now, schedule: MarketSchedule(calendar: MarketCalendar()))
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (USMarketEntry) -> Void) {
        completion(placeholder(in: context))
    }

    /// Four hours of minutes, renewed after two, so a late reload doesn't stop the clock.
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<USMarketEntry>) -> Void) {
        Task {
            let schedule = MarketSchedule(calendar: await MarketCalendarStore.current())
            let now = Date.now
            let entries = schedule.redraws(from: now, until: now.addingTimeInterval(4 * 60 * 60))
                .map { USMarketEntry(date: $0, schedule: schedule) }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(2 * 60 * 60))))
        }
    }
}
