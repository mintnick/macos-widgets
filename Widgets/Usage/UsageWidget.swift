import SwiftUI
import WidgetKit

struct UsageWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: UsageReport.widgetKind, provider: UsageProvider()) { entry in
            UsageView(date: entry.date, reports: entry.reports)
                .containerBackground(for: .widget) { UsageBackground() }
        }
        .configurationDisplayName("AI 用量")
        .description("Claude 和 ChatGPT 当前会话和每周的用量。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct UsageEntry: TimelineEntry {
    let date: Date
    let reports: [UsageService: UsageReport]
}

struct UsageProvider: TimelineProvider {
    func placeholder(in context: Context) -> UsageEntry {
        let now = Date.now
        func report(_ fiveHour: Int, _ weekly: Int) -> UsageReport {
            UsageReport(
                snapshot: UsageSnapshot(
                    fiveHour: .init(percentUsed: fiveHour, resets: now.addingTimeInterval(2 * 60 * 60)),
                    weekly: .init(percentUsed: weekly, resets: now.addingTimeInterval(4 * 24 * 60 * 60))),
                updated: now, attempted: now)
        }
        return UsageEntry(date: now, reports: [.claude: report(30, 6), .chatGPT: report(45, 20)])
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (UsageEntry) -> Void) {
        let reports = UsageReport.loadAll()
        completion(reports.isEmpty && context.isPreview
            ? placeholder(in: context) : UsageEntry(date: .now, reports: reports))
    }

    /// The app reloads the widget when a query brings something new. In between, these entries keep the
    /// wording up to date for a day. Renewed after six hours, in case a reload was missed.
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<UsageEntry>) -> Void) {
        let reports = UsageReport.loadAll()
        let now = Date.now
        let entries = UsageTimeline.redraws(of: reports, from: now, minutes: 24 * 60)
            .map { UsageEntry(date: $0, reports: reports) }
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(6 * 60 * 60))))
    }
}
