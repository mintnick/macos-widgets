import SwiftUI
import WidgetKit

struct USMarketWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "USMarket", provider: USMarketProvider()) { entry in
            USMarketView(date: entry.date, schedule: entry.schedule)
                .containerBackground(USMarketView.background, for: .widget)
        }
        .configurationDisplayName("美股时钟")
        .description("美股当前时段和剩余时间，按纽约时间显示。")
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

    /// Twelve hours of redraws, renewed after six, so a late reload doesn't stop the hand.
    /// The countdown runs by itself.
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<USMarketEntry>) -> Void) {
        Task {
            let schedule = MarketSchedule(calendar: await MarketCalendarStore.current())
            let now = Date.now
            let entries = schedule.redraws(from: now, until: now.addingTimeInterval(12 * 60 * 60))
                .map { USMarketEntry(date: $0, schedule: schedule) }
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(6 * 60 * 60))))
        }
    }
}
