import SwiftUI
import WidgetKit

struct WorldClockWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: "WorldClock", intent: WorldClockIntent.self, provider: WorldClockProvider()
        ) { entry in
            WorldClockView(
                date: entry.date, cities: entry.cities, hourStyle: entry.hourStyle, labelStyle: entry.labelStyle)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("世界时钟")
        .description("四个城市的时间，可选 12 或 24 小时制。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct WorldClockEntry: TimelineEntry {
    let date: Date
    let cities: [City]
    let hourStyle: HourStyle
    let labelStyle: LabelStyle

    init(date: Date, configuration: WorldClockIntent) {
        self.date = date
        cities = configuration.cities
        hourStyle = configuration.hourStyle
        labelStyle = configuration.labelStyle
    }
}

struct WorldClockProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> WorldClockEntry {
        WorldClockEntry(date: .now, configuration: WorldClockIntent())
    }

    func snapshot(for configuration: WorldClockIntent, in context: Context) async -> WorldClockEntry {
        WorldClockEntry(date: .now, configuration: configuration)
    }

    /// Four hours of minutes, renewed after two. That is about 12 reloads a day, well within the
    /// system's budget, and a reload can run two hours late before the clock stops.
    func timeline(for configuration: WorldClockIntent, in context: Context) async -> Timeline<WorldClockEntry> {
        let now = Date.now
        let entries = ClockSchedule.minutes(from: now, count: 240).map {
            WorldClockEntry(date: $0, configuration: configuration)
        }
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval(2 * 60 * 60)))
    }
}
