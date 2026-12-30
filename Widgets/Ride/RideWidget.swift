import AppIntents
import SwiftUI
import WidgetKit

struct RideWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "Ride", intent: RideIntent.self, provider: RideProvider()) { entry in
            RideView(content: entry.content)
                .containerBackground(.background, for: .widget)
        }
        .configurationDisplayName("骑行天气")
        .description("今明两天的雨和风是否适合骑车。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct RideIntent: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "骑行天气"
    static let description = IntentDescription("输入城市名，中英文都可以。")

    @Parameter(title: "城市", default: "奥克兰") var city: String
}

struct RideEntry: TimelineEntry {
    let date: Date
    let content: RideView.Content

    init(date: Date, content: RideView.Content) {
        self.date = date
        self.content = content
    }

    init(date: Date, saved: RideForecastStore.Saved) {
        self.init(date: date, content: .advice(
            place: [saved.place.name, saved.place.country].compactMap(\.self).joined(separator: " · "),
            today: RideAdvice(day: 0, at: date, forecast: saved.forecast),
            tomorrow: RideAdvice(day: 1, at: date, forecast: saved.forecast),
            isStale: date.timeIntervalSince(saved.fetched) > 12 * 60 * 60))
    }
}

struct RideProvider: AppIntentTimelineProvider {
    private static let sample = RideEntry(date: .now, content: .advice(
        place: "奥克兰 · 新西兰",
        today: .known(RideDay(wetHours: nil, rainChance: 10, wind: 14, gust: 28)),
        tomorrow: .known(RideDay(wetHours: 14..<17, rainChance: 80, wind: 24, gust: 46)),
        isStale: false))

    func placeholder(in context: Context) -> RideEntry { Self.sample }

    func snapshot(for configuration: RideIntent, in context: Context) async -> RideEntry {
        context.isPreview ? Self.sample : await entries(for: configuration, from: .now).entries[0]
    }

    /// Asks for a new forecast every eight hours, or after one hour if this one couldn't be read.
    /// In between, it redraws as hours of today pass.
    func timeline(for configuration: RideIntent, in context: Context) async -> Timeline<RideEntry> {
        let now = Date.now
        let (entries, isFresh) = await entries(for: configuration, from: now)
        return Timeline(entries: entries, policy: .after(now.addingTimeInterval((isFresh ? 8 : 1) * 60 * 60)))
    }

    /// A day's worth, so a late reload doesn't leave yesterday's advice on screen.
    private func entries(for configuration: RideIntent, from now: Date) async -> (entries: [RideEntry], isFresh: Bool) {
        let city = configuration.city.trimmingCharacters(in: .whitespacesAndNewlines)
        switch await RideForecastStore.current(for: city.isEmpty ? RidePlace.auckland.name : city) {
        case .unknownPlace: return ([RideEntry(date: now, content: .message("找不到「\(city)」"))], true)
        case .failed: return ([RideEntry(date: now, content: .message("无法读取天气"))], false)
        case .forecast(let saved):
            // Quarter hours, as some time zones are not whole hours from UTC.
            let quarter = 15.0 * 60
            let next = (now.timeIntervalSince1970 / quarter).rounded(.down) * quarter + quarter
            let dates = [now] + (0..<96).map { Date(timeIntervalSince1970: next + Double($0) * quarter) }
            return (dates.map { RideEntry(date: $0, saved: saved) }, saved.fetched >= now)
        }
    }
}
