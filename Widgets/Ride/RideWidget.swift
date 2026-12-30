import SwiftUI
import WidgetKit

struct RideWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "Ride", provider: RideProvider()) { entry in
            RideView(city: entry.city, problem: entry.problem, today: entry.today, tomorrow: entry.tomorrow)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("骑行天气")
        .description("所在地今明两天的雨和风是否适合骑车。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct RideEntry: TimelineEntry {
    let date: Date
    var city: String?
    var problem: String?
    var today = RideAdvice.unknown
    var tomorrow = RideAdvice.unknown
}

struct RideProvider: TimelineProvider {
    func placeholder(in context: Context) -> RideEntry {
        RideEntry(
            date: .now, city: "惠灵顿",
            today: .known(RideDay(wetHours: nil, rainChance: 10, wind: 14, gust: 28)),
            tomorrow: .known(RideDay(wetHours: 14..<17, rainChance: 80, wind: 24, gust: 46)))
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (RideEntry) -> Void) {
        if context.isPreview { return completion(placeholder(in: context)) }
        Task { completion(await Self.entries(from: .now).entries[0]) }
    }

    /// Asks for a new forecast every eight hours, or after one hour if this one couldn't be read.
    /// In between, it redraws as hours of today pass. The app reloads the widget when the Mac has moved.
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<RideEntry>) -> Void) {
        Task {
            let now = Date.now
            let (entries, isFresh) = await Self.entries(from: now)
            completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval((isFresh ? 8 : 1) * 60 * 60))))
        }
    }

    /// A day's worth, so a late reload doesn't leave yesterday's advice on screen.
    private static func entries(from now: Date) async -> (entries: [RideEntry], isFresh: Bool) {
        guard let place = RidePlace.load() else {
            return ([RideEntry(date: now, problem: "无法定位")], false)
        }
        let city = place.city ?? "当前位置"
        let (saved, isFresh) = await RideForecastStore.current(for: place)
        guard let saved else {
            return ([RideEntry(date: now, city: city, problem: "无法读取天气")], false)
        }
        // Quarter hours, as some time zones are not whole hours from UTC.
        let quarter = 15.0 * 60
        let next = (now.timeIntervalSince1970 / quarter).rounded(.down) * quarter + quarter
        let dates = [now] + (0..<96).map { Date(timeIntervalSince1970: next + Double($0) * quarter) }
        let entries = dates.map { date in
            let isOld = date.timeIntervalSince(saved.fetched) > 12 * 60 * 60
            return RideEntry(
                date: date, city: city, problem: isFresh ? (isOld ? "数据较旧" : nil) : "更新失败",
                today: RideAdvice(day: 0, at: date, forecast: saved.forecast),
                tomorrow: RideAdvice(day: 1, at: date, forecast: saved.forecast))
        }
        return (entries, isFresh)
    }
}
