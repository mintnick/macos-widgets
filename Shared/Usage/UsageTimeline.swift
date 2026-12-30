import Foundation

/// When the widget needs a new picture.
enum UsageTimeline {
    /// `date` itself, then each following minute at which a percentage or the wording changes.
    /// Drawing is what costs time, and most minutes look the same as the one before.
    static func redraws(of reports: [UsageService: UsageReport], from date: Date, minutes: Int) -> [Date] {
        let windows = UsageService.allCases.flatMap { service in
            [reports[service]?.snapshot?.fiveHour, reports[service]?.snapshot?.weekly].compactMap(\.self)
        }
        func content(at moment: Date) -> [String] {
            windows.map { window in
                "\(window.percentUsed(at: moment)) \(window.resets.map { UsageText.reset($0, at: moment) } ?? "")"
            }
        }

        var shown = content(at: date)
        return [date] + (1..<max(minutes, 1)).compactMap { minute in
            let moment = date.addingTimeInterval(Double(minute) * 60)
            let next = content(at: moment)
            guard next != shown else { return nil }
            shown = next
            return moment
        }
    }
}

extension UsageReport {
    /// Whether the widget shows the same for both, now and later. It doesn't show when they were read.
    func looksSame(as other: UsageReport) -> Bool {
        snapshot == other.snapshot && (errorMessage == nil) == (other.errorMessage == nil)
    }
}
