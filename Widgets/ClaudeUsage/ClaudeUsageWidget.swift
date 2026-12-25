import SwiftUI
import WidgetKit

struct ClaudeUsageWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: UsageReport.widgetKind, provider: ClaudeUsageProvider()) { entry in
            ClaudeUsageView(date: entry.date, report: entry.report)
                .containerBackground(for: .widget) { ClaudeUsageBackground() }
        }
        .configurationDisplayName("Claude 用量")
        .description("当前会话和每周的 Claude 用量。")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct ClaudeUsageEntry: TimelineEntry {
    let date: Date
    let report: UsageReport?
}

struct ClaudeUsageProvider: TimelineProvider {
    func placeholder(in context: Context) -> ClaudeUsageEntry {
        let now = Date.now
        return ClaudeUsageEntry(date: now, report: UsageReport(
            snapshot: UsageSnapshot(
                fiveHour: .init(percentUsed: 30, resets: now.addingTimeInterval(2 * 60 * 60)),
                weekly: .init(percentUsed: 6, resets: now.addingTimeInterval(4 * 24 * 60 * 60))),
            updated: now, attempted: now))
    }

    func getSnapshot(in context: Context, completion: @escaping @Sendable (ClaudeUsageEntry) -> Void) {
        let report = UsageReport.load()
        completion(report?.snapshot == nil && context.isPreview
            ? placeholder(in: context) : ClaudeUsageEntry(date: .now, report: report))
    }

    /// The app reloads the widget after each query. These entries only keep the wording up to date in
    /// between: every minute for an hour, then every ten minutes for the rest of the day.
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<ClaudeUsageEntry>) -> Void) {
        let report = UsageReport.load()
        let now = Date.now
        let minutes = Array(0..<60) + Array(stride(from: 60, to: 24 * 60, by: 10))
        let entries = minutes.map {
            ClaudeUsageEntry(date: now.addingTimeInterval(Double($0) * 60), report: report)
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}
